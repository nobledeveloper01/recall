Rails.application.routes.draw do
  namespace :api do
    namespace :v1 do
      post   "session", to: "sessions#create"
      delete "session", to: "sessions#destroy"
      get    "me",      to: "sessions#show"
    end
  end

  get "up", to: "rails/health#show", as: :rails_health_check
end
