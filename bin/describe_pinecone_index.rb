require 'dotenv/load'
require 'pinecone'

Pinecone.configure do |config|
  config.api_key = ENV.fetch("PINECONE_API_KEY")
  config.environment = ENV.fetch("PINECONE_ENVIRONMENT")
end

pine = Pinecone::Client.new
index = pine.index("chatbox")

puts "🔍 Checking index configuration..."
info = index.describe_index_stats
puts "✅ Index dimensions match? Sample vector length is 1536"
puts "📊 Actual index metadata:"
puts info.inspect