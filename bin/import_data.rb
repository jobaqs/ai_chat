# quick_import_4375.rb
require 'dotenv/load'
require 'csv'
require 'securerandom'
require 'ruby/openai'
require 'pinecone'
require 'nokogiri'

# Setup clients
openai = OpenAI::Client.new(access_token: ENV['OPENAI_API_KEY'])
Pinecone.configure do |c|
  c.api_key = ENV['PINECONE_API_KEY']
  c.environment = ENV['PINECONE_ENVIRONMENT']
end
pinecone = Pinecone::Client.new
index = pinecone.index(ENV['PINECONE_INDEX_NAME'])

# Find RA 4375 in your CSV
CSV.foreach('your_data.csv', headers: true) do |row|
  next unless row['reference_no'] == 'Republic Act No. 4375'
  
  puts "Found RA 4375! Uploading..."
  
  text = Nokogiri::HTML(row['content']).text.strip
  text = text[0...6000] if text.length > 6000  # Truncate if needed
  
  # Get embedding
  response = openai.embeddings(
    parameters: { model: "text-embedding-ada-002", input: text }
  )
  embedding = response["data"].first["embedding"]
  
  # Upload to Pinecone
  index.upsert(vectors: [{
    id: SecureRandom.uuid,
    values: embedding,
    metadata: {
      reference_no: row['reference_no'],
      date: row['doc_date'],
      text: text[0..1000]
    }
  }])
  
  puts "✅ Successfully uploaded RA 4375!"
  break
end