require 'dotenv/load'
require 'pinecone'

Pinecone.configure do |config|
  config.api_key = ENV.fetch("PINECONE_API_KEY")
  config.environment = ENV.fetch("PINECONE_ENVIRONMENT")
end

pine = Pinecone::Client.new
index_name = "chatbox2"

if pine.list_indexes.include?(index_name)
  puts "ℹ️ Index '#{index_name}' already exists."
else
  pine.create_index(
    name: index_name,
    dimension: 512, # for text-embedding-3-small
    metric: "cosine"
  )
  puts "✅ Created index '#{index_name}' with 512 dimensions."
end