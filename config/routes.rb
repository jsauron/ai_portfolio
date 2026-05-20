Rails.application.routes.draw do
  if Rails.env.development?
    mount LetterOpenerWeb::Engine, at: "/letter_opener"
    # Chrome DevTools : évite un RoutingError dans les logs pour ce chemin « well-known ».
    get "/.well-known/appspecific/com.chrome.devtools.json", to: proc { [ 204, {}, [] ] }
  end

  # Alias sans tiret (évite une 404 si l’URL est tapée à la main).
  get "/urbanassist", to: redirect("/urban-assist")

  namespace :cinemap, path: "cinemap" do
    root to: "movies#index"
    get "movies/:year", to: "movies#show", as: :movies_by_year
    get "movies/:year/data", to: "movies#data", as: :movies_data
    get "movies/:year/status", to: "movies#status", as: :movies_status
  end

  namespace :urban_assist, path: "urban-assist" do
    root to: "workspace#show"
    resources :chats, only: %i[destroy update] do
      resources :favorites, only: %i[create destroy]
    end
    resources :messages, only: [ :create ]
    resources :favorites, only: [ :index ]
  end

  root "pages#home"

  resources :projects, only: [ :index, :show ]

  get "/assistant", to: "assistant#index"
  post "/assistant/chat", to: "assistant#chat"
  post "/assistant/catalog_products", to: "assistant#create_catalog_product", as: :assistant_catalog_products
  delete "/assistant/catalog_products/:id", to: "assistant#destroy_catalog_product", as: :assistant_catalog_product
  post "/assistant/demo_orders", to: "assistant#create_demo_order", as: :assistant_demo_orders

  get "/cadrage-ecommerce", to: "framing#show", as: :cadrage_ecommerce
  post "/framing/analyze", to: "framing#analyze", as: :framing_analyze
  post "/framing/benchmark_reco", to: "framing#benchmark_reco", as: :framing_benchmark_reco

  get "/experiences", to: "pages#experiences"
  get "/contact", to: "pages#contact"
  post "/contact", to: "pages#send_contact"

  get "up" => "rails/health#show", as: :rails_health_check
end
