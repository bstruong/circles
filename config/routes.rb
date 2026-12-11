# frozen_string_literal: true

Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  # MCP Streamable HTTP (stateless). Bearer on every request including /mcp/health.
  # Orthogonal to Devise UI auth and to FRIDAY chat tools. Tools: Circles::Mcp.tools.
  mount Circles::Mcp.rack_app => "/mcp"

  devise_for :users,
    skip: [ :registrations, :passwords ],
    controllers: { sessions: "users/sessions" }

  # Solid Queue Mission Control. Auth via ApplicationController (Devise +
  # CIRCLES_DEV_AUTH_BYPASS); HTTP Basic is disabled in the initializer.
  mount MissionControl::Jobs::Engine, at: "/jobs"

  # Auth is enforced in ApplicationController (not Devise route constraints)
  # so CIRCLES_DEV_AUTH_BYPASS / Rails.env.development? can auto-sign the seed owner.
  get "conference", to: "conference/dashboards#show", as: :conference_root
  namespace :conference do
    resources :events, only: :create
    resources :connections, only: :create do
      resources :touches, only: :create
    end
  end
  get "employment", to: "employment/dashboards#show", as: :employment_root
  namespace :employment do
    get "outreach", to: "outreach#index", as: :outreach
    get "outreach/opportunities/:id", to: "outreach_opportunities#show", as: :outreach_opportunity
    get "outreach/contacts/:id", to: "outreach_contacts#show", as: :outreach_contact
    resource :outreach_inbound, only: %i[new create], path: "outreach/inbound", controller: "outreach_inbounds"
    resources :jobs, only: :update
    resources :boards, only: :create
    resources :ats_assists, only: :create do
      post :extract, on: :member
    end
    resources :applications, only: %i[create update]
    resource :discover, only: :create
  end


  get "clients", to: "clients/dashboards#show", as: :clients_root
  namespace :clients do
    resources :leads, only: [ :create, :update ] do
      resources :drafts, only: :create
    end
    resources :drafts, only: :update
  end
  get "settings", to: "settings#show", as: :settings
  namespace :friday do
    resources :chats, only: :create
    resources :tool_calls, only: :create
  end

  root "conference/dashboards#show"
end
