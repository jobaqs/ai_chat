require 'dotenv/load'
require 'pinecone'

Pinecone.configure do |config|
  config.api_key = ENV.fetch("PINECONE_API_KEY")
  config.environment = ENV.fetch("PINECONE_ENVIRONMENT")
end

pine = Pinecone::Client.new
index_name = "chatbox2"

if pine.list_indexes.include?(index_name)
  puts "🧹 Deleting existing index '#{index_name}'..."
  pine.delete_index(index_name)
  sleep 3 # Wait a moment for deletion to complete
end

puts "🔧 Creating new index '#{index_name}' with 1536 dimensions..."
pine.create_index(name: index_name, dimension: 1536, metric: "cosine")
puts "✅ Index '#{index_name}' has been reset."