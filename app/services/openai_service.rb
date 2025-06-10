require 'openai'

class OpenaiService
  def initialize
    @client = OpenAI::Client.new(access_token: ENV['OPENAI_API_KEY'])
  end

  # Embeds text using OpenAI's embedding endpoint
  def embed_text(text)
    response = @client.embeddings(
      parameters: {
        model: "text-embedding-ada-002",
        input: text
      }
    )
    response.dig("data", 0, "embedding")
  end

  # Gets GPT answer based on context and question
  def ask(prompt)
    response = @client.chat(
      parameters: {
        model: "gpt-4",
        messages: [
          { role: "system", content: "You are a helpful legal assistant." },
          { role: "user", content: prompt }
        ],
        temperature: 0.2
      }
    )
    response.dig("choices", 0, "message", "content")
  end
end