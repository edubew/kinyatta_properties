Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token
  root "properties#index"

  resources :properties, only: %i[index show] do
    resources :enquiries, only: :create
  end


  namespace :admin do
    root "dashboard#show"
    resources :properties, except: :destroy do
      resources :photos, only: :destroy, controller: "property_photos" do
        member { patch :cover }
      end
    end
    resources :enquiries, only: %i[index show update]
    resources :agents, except: %i[show destroy] do
      member do
        patch :deactivate
        patch :reactivate
      end
    end
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
