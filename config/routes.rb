Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token
  root "properties#index"

  resources :properties, only: %i[index show] do
    resources :enquiries, only: :create
  end


  namespace :admin do
    root "dashboard#show"
    resources :properties, except: :destroy
    resources :enquiries, only: %i[index show update]
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
