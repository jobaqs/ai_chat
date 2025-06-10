require 'dotenv/load'
require 'openai'

puts "🔍 ENV Loaded. Your API key is: #{ENV['OPENAI_API_KEY']&.slice(0, 8)}..."

OpenAI.configure do |config|
  config.access_token = ENV.fetch("OPENAI_API_KEY")
end

begin
  client = OpenAI::Client.new
  result = client.embeddings(parameters: {
    model: "text-embedding-3-small",
    input: "test"
  })
  puts result["data"] ? "✅ OpenAI is working!" : "❌ API call failed."
rescue => e
  puts "❌ OpenAI error: #{e.message}"
end