class AuthenticatedConstraint
  def matches?(request)
    session_id = request.cookie_jar.signed[:session_id]
    session_id.present? && Session.exists?(id: session_id)
  end
end

Rails.application.routes.draw do
  scope module: :auth do
    resource :session
    resource :registration, only: %i[new create]
    resource :username_availability, only: :show

    resources :passwords, param: :token
  end

  constraints(AuthenticatedConstraint.new) do
    root "home#show"
  end

  root "landing#show", as: :unauthenticated_root

  get "up" => "rails/health#show", as: :rails_health_check

  resources :ssh_keys, only: %i[index new create destroy]
  resources :access_tokens, only: %i[index new create update destroy]
  resources :repositories, only: %i[new create]
  resources :agents, only: %i[index show] do
    resource :activation, only: %i[create destroy], controller: "account_agents"
  end
  scope ":username/:repository_slug.git", module: :repositories, format: false,
    constraints: { username: /[a-z][a-z0-9_]*/, repository_slug: /[a-z0-9][a-z0-9._-]*/ } do
    get "info/refs", to: "git_http#info_refs", as: :repository_git_info_refs
    post "git-upload-pack", to: "git_http#upload_pack", as: :repository_git_upload_pack
    post "git-receive-pack", to: "git_http#receive_pack", as: :repository_git_receive_pack
  end

  resources :provider_credentials, only: %i[index new create destroy]
  resources :runs, only: :index
  resource :settings, only: %i[show update]
  get "settings/:section", to: "settings#show", as: :settings_section, constraints: { section: /preferences|labels/ }
  namespace :settings do
    resources :labels, only: %i[create update destroy]
  end
  resource :theme, only: :update
  resource :zoom, only: :update
  resource :locale, only: :update

  scope ":username", constraints: { username: /[a-z][a-z0-9_]*/ } do
    get "/", to: "users#show", as: :user
    get "repositories", to: "users/repositories#index", as: :user_repositories
    resources :tasks, only: %i[index new create show], module: :users, as: :user_tasks do
      get :drafts, on: :collection
      delete :draft, on: :member, action: :discard_draft
      patch :cancel, on: :member
      patch :agents, on: :member, action: :update_agents
      patch :labels, on: :member, action: :update_labels
      patch :assignee, on: :member, action: :update_assignee
      resources :wizards, only: %i[show update], controller: "task_wizards" do
        post :publish, on: :member
      end
      resources :conversations, only: :index, controller: "task_conversations"
      resources :agents, only: :index, controller: "task_agents"
      resources :runs, only: %i[index create], controller: "agent_runs" do
        get :diff, on: :member
        post :approve, on: :member
      end
      resources :comments, only: :create, controller: "task_comments" do
        post :preview, on: :collection
      end
    end
    get "stars", to: "users/stars#index", as: :user_stars
    scope "repositories/:repository_slug/commits/:commit_id", as: :repository_commit, constraints: { commit_id: /[0-9a-f]{40}|[0-9a-f]{64}/ }, format: false do
      get "/", to: "repositories/sections#show", defaults: { section: "code" }, as: :snapshot
      get "diff", to: "repositories/commit_diffs#show", as: :diff
      post "revert", to: "repositories/commit_reverts#create", as: :revert
      get "tree/*path", to: "repositories/trees#show", as: :tree
      get "blob/*path", to: "repositories/blobs#show", as: :blob
      get "raw/*path", to: "repositories/raws#show", as: :raw
      get "history(/*path)", to: "repositories/commits#index", as: :history
      get "tree_nodes", to: "repositories/tree_nodes#index", as: :tree_nodes
      get "paths", to: "repositories/paths#index", as: :paths, defaults: { format: :json }
      get "archive/:archive_format", to: "repositories/archives#show", as: :archive
    end
    resources :repositories, only: [], param: :slug do
      get "blob/*path", to: "repositories/blobs#show", as: :blob, format: false
      get "raw/*path", to: "repositories/raws#show", as: :raw, format: false
      get "tree/*path", to: "repositories/trees#show", as: :tree, format: false
      get "commits(/*path)", to: "repositories/commits#index", as: :commits, format: false
      get "tree_nodes", to: "repositories/tree_nodes#index", as: :tree_nodes
      get "paths", to: "repositories/paths#index", as: :paths, defaults: { format: :json }
      get "archive/*ref", to: "repositories/archives#show", as: :archive, format: false
      get "new(/*directory)", to: "repositories/file_edits#new", as: :new_file, format: false
      post "new(/*directory)", to: "repositories/file_edits#create", format: false
      get "edit/*path", to: "repositories/file_edits#edit", as: :edit_file, format: false
      patch "edit/*path", to: "repositories/file_edits#update", format: false
      post "edit_preview", to: "repositories/file_edits#preview", as: :file_edit_preview
      post "edit_highlight", to: "repositories/file_edits#highlight", as: :file_edit_highlight
      resources :tasks, only: %i[index new create show], module: :users do
        patch :cancel, on: :member
        resources :comments, only: :create, controller: "task_comments"
      end
      resources :pull_requests, only: %i[index new create show], module: :repositories do
        get :branch_check, on: :collection
        get :changes, on: :member
        get :commits, on: :member
        patch :close, on: :member
        resources :comments, only: :create, controller: "pull_request_comments"
        resource :merge, only: :create, controller: "pull_request_merges"
        resource :revert, only: :create, controller: "pull_request_reverts"
      end
      get ":section", to: "repositories/sections#show", as: :section, constraints: { section: /agents|actions|settings|runs|memory/ }
      resources :branches, only: %i[index create], module: :repositories do
        get :compare, on: :collection, format: false
      end
      get "branches/:branch_name", to: "repositories/sections#show", as: :branch, constraints: { branch_name: /.+/ }, defaults: { section: "code" }, format: false
    end
    get "repositories/:repository_slug", to: "repositories/sections#show", as: :repository, defaults: { section: "code" }
    delete "repositories/:repository_slug", to: "repositories#destroy"
  end
end
