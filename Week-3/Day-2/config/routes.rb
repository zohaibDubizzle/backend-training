Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check
  get "health" => "health#show"

  namespace :api do
    namespace :v1 do
      post "login" => "sessions#create"
      get "stats" => "stats#show"

      resources :cars do
        resources :inspections, only: %i[index show create]
      end

      resources :dealers, only: :index do
        resources :cars, only: :index, controller: "dealer_cars"
      end
    end
  end
end
