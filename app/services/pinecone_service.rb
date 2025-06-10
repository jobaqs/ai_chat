def vector_index
  @vector_index ||= Pinecone::Vector.new(
    api_key: ENV.fetch("PINECONE_API_KEY"),
    environment: ENV.fetch("PINECONE_ENVIRONMENT"),
    project_name: ENV.fetch("PINECONE_PROJECT_NAME"),
    index_name: ENV.fetch("PINECONE_INDEX_NAME")
  )
end