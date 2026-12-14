Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check
  get "health" => "health#show"

  namespace :api do
    namespace :v1 do
      resources :cars do
        resources :inspections, only: %i[index show create]
      end

      resources :dealers, only: [] do
        resources :cars, only: :index, controller: "dealer_cars"
      end
    end
  end
end
