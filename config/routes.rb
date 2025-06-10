
Rails.application.routes.draw do
  root "chat#index"
  # Enhanced chat routes
  get 'chat', to: 'chat#index'
  post 'chat', to: 'chat#create'
  delete 'chat', to: 'chat#clear'
  
  # Document viewing and management
  get 'chat/document/:id', to: 'chat#document', as: 'chat_document'
  get 'chat/browse', to: 'chat#browse', as: 'chat_browse'
  get 'chat/categories', to: 'chat#categories', as: 'chat_categories'
  get 'chat/stats', to: 'chat#stats', as: 'chat_stats'


end