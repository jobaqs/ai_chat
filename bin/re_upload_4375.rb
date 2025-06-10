# re_upload_4375.rb
require 'dotenv/load'
require 'csv'
require 'securerandom'
require 'ruby/openai'
require 'pinecone'
require 'nokogiri'

# Setup
openai = OpenAI::Client.new(access_token: ENV['OPENAI_API_KEY'])
Pinecone.configure do |c|
  c.api_key = ENV['PINECONE_API_KEY']
  c.environment = ENV['PINECONE_ENVIRONMENT']
end
pinecone = Pinecone::Client.new
index = pinecone.index(ENV['PINECONE_INDEX_NAME'])

puts "Looking for RA 4375 in CSV..."

CSV.foreach('your_data.csv', headers: true) do |row|
  if row['reference_no'] == 'Republic Act No. 4375'
    puts "✅ Found RA 4375 in CSV!"
    puts "   Date: #{row['doc_date']}"
    puts "   Content length: #{row['content']&.length} chars"
    
    text = Nokogiri::HTML(row['content']).text.strip
    text = text[0...6000] if text.length > 6000
    
    puts "   Processed text length: #{text.length} chars"
    puts "   Text preview: #{text[0..200]}..."
    
    # Get embedding
    response = openai.embeddings(
      parameters: { model: "text-embedding-ada-002", input: text }
    )
    embedding = response["data"].first["embedding"]
    
    # Generate unique ID
    doc_id = "ra-4375-#{SecureRandom.hex(8)}"
    puts "   Using ID: #{doc_id}"
    
    # Upload with verbose logging
    result = index.upsert(vectors: [{
      id: doc_id,
      values: embedding,
      metadata: {
        reference_no: row['reference_no'],
        date: row['doc_date'],
        text: text[0..1000]
      }
    }])
    
    puts "   Upload result: #{result}"
    puts "✅ Successfully uploaded RA 4375!"
    
    # Verify it was uploaded
    sleep(2) # Wait for indexing
    
    verify_response = openai.embeddings(
      parameters: { model: "text-embedding-ada-002", input: "Republic Act No. 4375" }
    )
    verify_embedding = verify_response["data"].first["embedding"]
    
    search_results = index.query(vector: verify_embedding, top_k: 3, include_metadata: true)
    
    puts "\n=== VERIFICATION SEARCH ==="
    search_results["matches"].each_with_index do |match, i|
      ref = match.dig('metadata', 'reference_no')
      puts "#{i+1}. #{ref} (score: #{match['score']&.round(3)})"
    end
    
    break
  end
end

puts "Done!"