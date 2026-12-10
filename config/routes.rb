Rails.application.routes.draw do
  root "home#index"

  resource :session
  resource :registration, only: %i[new create]
  resource :dashboard, only: :show

  resources :bands, only: %i[index show edit update]
  resources :venues, only: %i[index show edit update]
  resources :slots, only: %i[show new create destroy]
  resources :bookings, only: :create do
    member do
      post :accept
      post :decline
      post :cancel
    end
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
