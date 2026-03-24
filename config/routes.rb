Rails.application.routes.draw do
  root "pages#home"

  resources :projects, only: [ :index, :show ]

  get "/assistant", to: "assistant#index"
  post "/assistant/chat", to: "assistant#chat"
  get "/contact", to: "pages#contact"
  post "/contact", to: "pages#send_contact"
end
