Rails.application.routes.draw do
  mount RailsEventStore::Browser => "/res" if Rails.env.development?

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check


    namespace :api do
      resources :events, only: [ :index ] do
        member do
          post :upvote, controller: :event_votes
          post :downvote, controller: :event_votes
        end
      end
    end
end
