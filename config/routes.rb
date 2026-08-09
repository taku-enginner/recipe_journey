Rails.application.routes.draw do
  resource :session
  resource :registration, only: %i[ new create ]
  resources :passwords, param: :token

  get  "record"          => "quick_records#new",      as: :new_record
  get  "record/new_dish" => "quick_records#new_dish", as: :new_record_dish
  post "record"          => "quick_records#create",   as: :records

  resources :recipe_books do
    resource :completion, only: :show

    resources :recipes, except: %i[ index new ] do
      resources :cooking_records, except: %i[ index show ]
      resource :bookmark, only: %i[ create destroy ]
      resource :favorite, only: %i[ create destroy ]
    end
  end
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "home#show"
end
