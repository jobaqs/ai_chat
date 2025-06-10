require 'pinecone'


Pinecone.configure do |config|
  config.api_key = ENV['PINECONE_API_KEY']
  config.environment = ENV['PINECONE_ENVIRONMENT'] # e.g., "us-west1-gcp"
end

pine = Pinecone::Client.new
index_name = "chatbox"

unless pine.list_indexes.include?(index_name)
  pine.create_index(name: index_name, dimension: 512)
  puts "✅ Created Pinecone index with 512 dimensions"
end