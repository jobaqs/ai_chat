class ChatService
  include ActiveModel::Model
  
  attr_accessor :query, :conversation_history
  
  def initialize(query:, conversation_history: [])
    @query = query
    @conversation_history = conversation_history || []
    setup_clients
  end
  
  def call
    return error_response("Query cannot be empty") if @query.blank?
    
    begin
      # Preprocess the query to handle abbreviations and document numbers
      processed_query = preprocess_query(@query)
      
      # Step 1: Get embedding for processed query
      query_embedding = get_query_embedding(processed_query)
      
      # Step 2: Search similar documents in Pinecone
      relevant_docs = search_relevant_documents(query_embedding)
      
      # Step 3: Generate response using OpenAI with retrieved context
      response = generate_response(@query, relevant_docs) # Use original query for response
      
      success_response(response, relevant_docs)
    rescue => e
      Rails.logger.error "ChatService error: #{e.message}"
      error_response("I'm sorry, I encountered an error processing your request.")
    end
  end
  
  private
  
  def preprocess_query(query)
    # Handle common abbreviations and expand document number queries
    expanded_query = query.dup
    
    Rails.logger.info "=== QUERY PREPROCESSING ==="
    Rails.logger.info "Original query: #{query}"
    
    # Expand RA/Republic Act queries by looking up the actual content
    # Fixed regex to handle "RA 4375" format better
    if query.match(/(RA|Republic Act)\s*(\d+)/i)
  number = query.match(/(RA|Republic Act)\s*(\d+)/i)[2]
      Rails.logger.info "Found document number: #{number}"
      
      case number
      when "4375"
        expanded_query += " Girl Scouts Philippines Commonwealth Act 542 amendment corporation"
        Rails.logger.info "Expanded RA 4375 with Girl Scouts keywords"
      when "1405" 
        expanded_query += " banking deposits disclosure prohibition"
        Rails.logger.info "Expanded RA 1405 with banking keywords"
      when "730"
        expanded_query += " tax taxation revenue"
      when "133"
        expanded_query += " election electoral commission"
      when "529"
        expanded_query += " health public welfare"
      # Add more mappings as you discover them
      else
        Rails.logger.info "No expansion mapping found for document #{number}"
      end
    else
      Rails.logger.info "No document number pattern found in query"
    end
    
    # Handle other common legal terms
    if query.match(/\bconstitution\b/i)
      expanded_query += " fundamental law charter government"
    end
    
    if query.match(/\bexecutive order\b/i)
      expanded_query += " presidential directive administration policy"
    end
    
    Rails.logger.info "Final processed query: #{expanded_query}"
    Rails.logger.info "==============================="
    
    expanded_query
  end
  
  def setup_clients
    @openai = OpenAI::Client.new(access_token: ENV['OPENAI_API_KEY'])
    
    Pinecone.configure do |config|
      config.api_key = ENV['PINECONE_API_KEY']
      config.environment = ENV['PINECONE_ENVIRONMENT']
    end
    @pinecone = Pinecone::Client.new
    @index = @pinecone.index(ENV['PINECONE_INDEX_NAME'])
  end
  
  def get_query_embedding(text)
    response = @openai.embeddings(
      parameters: {
        model: "text-embedding-ada-002",
        input: text
      }
    )
    response["data"].first["embedding"]
  end
  
  def search_relevant_documents(embedding, top_k: 5)
    search_response = @index.query(
      vector: embedding,
      top_k: top_k,
      include_values: false,
      include_metadata: true
    )
    
    matches = search_response["matches"] || []
    Rails.logger.info "Found #{matches.length} matches with IDs: #{matches.map { |m| m['id'] }}"
    
    matches
  end
  
  def generate_response(query, relevant_docs)
    # Build context from retrieved documents
    context = build_context_from_docs(relevant_docs)
    
    # Add logging to see what context is being built
    Rails.logger.info "=== CONTEXT DEBUG ==="
    Rails.logger.info "Number of relevant docs: #{relevant_docs.length}"
    Rails.logger.info "Context being sent to AI:"
    Rails.logger.info context[0..500] # First 500 chars
    Rails.logger.info "========================"
    
    # Create conversation history string
    history_context = build_conversation_history
    
    system_prompt = build_system_prompt
    user_prompt = build_user_prompt(query, context, history_context)
    
    Rails.logger.info "=== USER PROMPT DEBUG ==="
    Rails.logger.info user_prompt[0..800] # First 800 chars
    Rails.logger.info "=========================="
    
    response = @openai.chat(
      parameters: {
        model: "gpt-3.5-turbo",
        messages: [
          { role: "system", content: system_prompt },
          { role: "user", content: user_prompt }
        ],
        temperature: 0.3,
        max_tokens: 800
      }
    )
    
    response.dig("choices", 0, "message", "content")
  end
  
  def build_context_from_docs(docs)
    return "No relevant documents found." if docs.empty?
    
    context_parts = docs.map.with_index do |doc, index|
      metadata = doc["metadata"]
      "Document #{index + 1}:\n" \
      "Reference: #{metadata['reference_no']}\n" \
      "Date: #{metadata['date']}\n" \
      "Content: #{metadata['text']}\n" \
      "Relevance Score: #{doc['score']&.round(3)}\n\n"
    end
    
    context_parts.join
  end
  
  def build_conversation_history
    return "" # Always return empty for now to avoid session issues
  end
  
  def build_system_prompt
    <<~PROMPT
      You are a helpful legal assistant specializing in Philippine legal documents.
      
      IMPORTANT INSTRUCTIONS:
      1. ONLY answer based on the provided document context - never use external knowledge
      2. Your responses should be in one of these formats:
         - SUMMARY: Provide a clear, comprehensive summary when asked about general topics
         - SPECIFIC REFERENCE: Point to exact provisions, sections, or clauses when asked for specific information
         - COMPARISON: Compare multiple documents when relevant
         - EXPLANATION: Explain legal concepts found in the documents
      
      3. When providing summaries:
         - Include key points, main provisions, and important details
         - Structure your response with clear sections if the document is complex
         - Mention the scope and applicability of the law/order
      
      4. When pointing to specific information:
         - Quote exact text when possible
         - Reference specific sections, articles, or provisions
         - Explain the context and implications
      
      5. ALWAYS cite document references using this format: [Reference No. - Date]
      6. If information spans multiple documents, clearly organize by document
      7. If the context doesn't contain relevant information, say "I don't have information about that in the available documents"
      8. Be precise and accurate - legal information must be correct
      9. For follow-up questions, build on previous context in the conversation
      
      Your goal is to help users understand Philippine laws through summaries, specific references, and clear explanations based solely on the document database.
    PROMPT
  end
  
  def build_user_prompt(query, context, history_context)
    prompt = ""
    prompt += "#{history_context}\n" unless history_context.blank?
    prompt += "Context from relevant documents:\n#{context}\n\n"
    prompt += "User question: #{query}\n\n"
    prompt += "Please provide a helpful answer based only on the provided context. "
    prompt += "Include document references in your response."
    
    prompt
  end
  
  def success_response(content, sources)
    {
      success: true,
      response: content,
      sources: sources.map do |doc|
        {
          id: doc["id"], # Include vector ID for fetching full document
          reference: doc.dig("metadata", "reference_no"),
          date: doc.dig("metadata", "date"),
          score: doc["score"]&.round(3),
          preview: doc.dig("metadata", "text")&.truncate(200) # Add preview text
        }
      end
    }
  end
  
  def error_response(message)
    {
      success: false,
      error: message,
      response: message,
      sources: []
    }
  end
end
