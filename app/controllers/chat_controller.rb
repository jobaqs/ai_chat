# app/controllers/chat_controller.rb
class ChatController < ApplicationController
  # Disable session and cookies entirely for this controller
  skip_before_action :verify_authenticity_token
  before_action :disable_sessions
  after_action :prevent_session_storage
  
  def index
    # Main chat interface
  end
  
  def create
    chat_service = ChatService.new(
      query: params[:message],
      conversation_history: [] # No conversation history to avoid session cookie overflow
    )
    
    result = chat_service.call
    
    # No session storage - eliminates cookie overflow issues
    
    render json: result
  end
  
  def clear
    # Just return success since we're not storing sessions
    render json: { success: true, message: "Chat cleared" }
  end
  
  def document
    # Fetch and display full document content
    document_id = params[:id]
    
    begin
      # Get document from Pinecone by ID
      response = get_pinecone_index.fetch(ids: [document_id])
      
      if response["vectors"] && response["vectors"][document_id]
        vector_data = response["vectors"][document_id]
        metadata = vector_data["metadata"]
        
        render json: {
          success: true,
          document: {
            id: document_id,
            reference_no: metadata["reference_no"],
            date: metadata["date"],
            content: metadata["text"],
            full_content: fetch_full_document_content(metadata["reference_no"]) # Optional: get full content from original source
          }
        }
      else
        render json: { success: false, error: "Document not found" }
      end
    rescue => e
      Rails.logger.error "Document fetch error: #{e.message}"
      render json: { success: false, error: "Failed to load document" }
    end
  end
  
  private
  
  def disable_sessions
    request.session_options[:skip] = true
  end
  
  def prevent_session_storage
    # Completely clear any session data that might have been set
    session.clear if session.respond_to?(:clear)
    request.session_options[:skip] = true
  end
  
  def get_pinecone_index
    Pinecone.configure do |config|
      config.api_key = ENV['PINECONE_API_KEY']
      config.environment = ENV['PINECONE_ENVIRONMENT']
    end
    pinecone = Pinecone::Client.new
    pinecone.index(ENV['PINECONE_INDEX_NAME'])
  end
  
  def fetch_full_document_content(reference_no)
    # Optional: If you have the original documents stored elsewhere
    # You can implement logic here to fetch the full content
    # For now, we'll use what's stored in Pinecone metadata
    nil
  end
end