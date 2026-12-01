Rails.application.routes.draw do
  devise_for :users, controllers: { registrations: "users/registrations" }
  root "posts#index"
  resources :posts, only: [ :show, :create ], param: :public_id
  get "users/:username", to: "profiles#show", as: :profile
  get "up" => "rails/health#show", as: :rails_health_check
  get ".well-known/webfinger", to: "federation#webfinger"
  get "users/:username/outbox", to: "federation#outbox", as: :outbox
  post "users/:username/inbox", to: "inboxes#create", as: :inbox
  get "users/:username/followers", to: "federation#followers", as: :followers
  get "users/:username/following", to: "federation#following", as: :following
  get "posts/:public_id/activity", to: "federation#activity", as: :post_activity
end
