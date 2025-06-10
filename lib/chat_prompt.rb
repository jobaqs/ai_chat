module ChatPrompt
  def self.generate(question:, context:)
    <<~PROMPT
      Given the following legal document excerpts, answer the question below concisely and accurately.

      CONTEXT:
      #{context}

      QUESTION:
      #{question}

      Answer:
    PROMPT
  end
end