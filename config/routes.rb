Rails.application.routes.draw do
  devise_for :users, controllers: { registrations: "users/registrations" }
  root "posts#index"
  resources :posts, only: [ :show, :create ], param: :public_id
  get "users/:username", to: "profiles#show", as: :profile
  get "up" => "rails/health#show", as: :rails_health_check
end
