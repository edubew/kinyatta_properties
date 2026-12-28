Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token
  root "properties#index"

  get "about", to: "public_pages#about"
  get "contact", to: "public_pages#contact"
  get "faqs", to: "public_pages#faqs"

  post "enquiries", to: "enquiries#general", as: :general_enquiries

  namespace :property_assistant do
    get "search", action: :search
    get "agents", action: :agents
    post "submit", action: :submit
  end

  resources :properties, only: %i[index show] do
    resources :enquiries, only: :create
  end

  resources :listing_requests, only: %i[new create]

  namespace :admin do
    root "dashboard#show"
    resources :properties, except: :destroy do
      resources :photos, only: :destroy, controller: "property_photos" do
        member { patch :cover }
      end
    end

    resources :enquiries, only: %i[index show update] do
      member do
        post :save_contact
        patch :link_contact
      end
    end

    resources :notifications, only: :index do
      collection { patch :mark_all_read }
    end

    resources :listing_requests, only: %i[index show update] do
      member do
        get :new_property
        post :create_property
      end
    end

    resources :contacts, except: :destroy do
      resources :interactions, only: :create
      resource :stage, only: :update, controller: "contact_stages"
      resource :assignment, only: :update, controller: "contact_assignments"
    end

    resource :pipeline, only: :show, controller: "pipeline"

    resources :follow_ups, only: %i[index new create edit update] do
      member do
        patch :complete
      end
    end

    resources :agents, except: %i[show destroy] do
      member do
        patch :deactivate
        patch :reactivate
      end
    end
  end

  get "up" => "rails/health#show", as: :rails_health_check
end
