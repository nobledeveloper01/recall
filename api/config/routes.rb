Rails.application.routes.draw do
  namespace :api do
    namespace :v1 do
      post   "session", to: "sessions#create"
      delete "session", to: "sessions#destroy"
      get    "me",      to: "sessions#show"

      get  "queue",         to: "queue#show"
      post "queue/answers", to: "queue#answer"

      get  "courses",             to: "courses#index"
      get  "courses/:slug",       to: "courses#show"
      post "courses/:slug/enrol", to: "courses#enrol"
    end
  end

  get "up", to: "rails/health#show", as: :rails_health_check
end
