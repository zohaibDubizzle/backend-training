Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check
  get "health" => "health#show"

  if defined?(Rswag::Ui)
    mount Rswag::Api::Engine => "/api-docs"
    mount Rswag::Ui::Engine => "/api-docs"
  end

  namespace :api do
    namespace :v1 do
      post "login" => "sessions#create"
      get "stats" => "stats#show"
      post "webhooks/inspections" => "inspection_webhooks#create"

      resources :cars do
        resources :inspections, only: %i[index show create]
        resources :offers, only: :create
      end

      resources :offers, only: [] do
        post :accept, on: :member
      end

      resources :dealers, only: :index do
        resources :cars, only: :index, controller: "dealer_cars"
      end
    end
  end
end
