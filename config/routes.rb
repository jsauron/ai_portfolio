Rails.application.routes.draw do
  if Rails.env.development?
    mount LetterOpenerWeb::Engine, at: "/letter_opener"
  end

  root "pages#home"

  resources :projects, only: [ :index, :show ]

  get "/assistant", to: "assistant#index"
  post "/assistant/chat", to: "assistant#chat"
  get "/experiences", to: "pages#experiences"
  get "/contact", to: "pages#contact"
  post "/contact", to: "pages#send_contact"
end
