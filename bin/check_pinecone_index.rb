require 'dotenv/load'
require 'pinecone'

Pinecone.configure do |config|
  config.api_key = ENV.fetch("PINECONE_API_KEY")
  config.environment = ENV.fetch("PINECONE_ENVIRONMENT")
end

pine = Pinecone::Client.new
index_name = "chatbox"


if pine.list_indexes.include?(index_name)
  puts "✅ Index '#{index_name}' exists"
  index = pine.index(index_name)
  info = index.describe_index
  puts "Dimension: #{info['dimension']}"
  puts "Metric: #{info['metric']}"
else
  puts "❌ Index '#{index_name}' does not exist"
end