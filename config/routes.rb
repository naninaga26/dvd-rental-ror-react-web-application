Rails.application.routes.draw do
  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # OpenAPI / Swagger UI — see docs/API_GUIDE.md
  mount Rswag::Api::Engine => "/api-docs"
  mount Rswag::Ui::Engine => "/api-docs"

  namespace :api do
    namespace :v1 do
      resources :films
      resources :categories
      resources :actors
      resources :customers, except: :destroy
      resources :inventories
      resources :stores
      resources :staffs, path: "staff"
      resources :rentals, only: [:index, :show, :create] do
        member { patch :return }
      end
      resources :payments, only: [:index, :show, :create]
    end
  end
end
