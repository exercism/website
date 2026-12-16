# ### #
# API #
# ### #
namespace :api do
  namespace :v1 do # rubocop:disable Naming/VariableNumber
    get "ping" => "ping#index"
    get "validate_token" => "validate_token#index"

    resources :solutions, only: %i[show update] do
      get :latest, on: :collection
      get 'files/*filepath', to: 'files#show', format: false, as: "file"
    end

    resources :tracks, only: [:show]
  end

  resource :user, only: %i[show update] do
    patch :activate_insiders
    resource :profile_photo, only: %i[destroy], controller: "users/profile_photos"
  end

  resource :profile, only: %i[create destroy]
  resources :watched_videos, only: :create

  resource :journey_overview, only: [:show], controller: "journey_overview"

  scope :v2 do
    get "ping" => "ping#index"
    get "validate_token" => "validate_token#index"
    get "hiring/testimonials" => "hiring#testimonials"
    post "unsubscribe" => "unsubscribe#create", as: :unsubscribe

    # Public, anonymous, CDN-cacheable user identity data.
    get "users/:handle" => "users/public#show", as: :public_user

    # Public, anonymous, CDN-cacheable code sample for the sign-up code check.
    get "tracks/:track_slug/sign_up_snippet" => "tracks/sign_up_snippets#show", as: :track_sign_up_snippet

    # Analytics events reported by the browser.
    resources :events, only: [:create]

    # Images added in a composer, such as the forum's.
    resources :uploaded_images, only: [:create]

    # exercism-agent's API for tasks (see docs/context/tasks.md).
    namespace :tasks do
      resources :pending_items, only: [:index]
      scope "items/:type/:id", constraints: { type: /github_issue|github_pull_request|forum_thread/ } do
        patch :handled, to: "handled_items#update", as: :handled_item
        patch :no_task, to: "items_needing_no_task#update", as: :item_needing_no_task
      end
    end
    resources :tasks, only: %i[create update], param: :uuid do
      resources :items, only: [:create], controller: "tasks/items"
      delete "items/:type/:id", to: "tasks/items#destroy", as: :item
      resource :people, only: [:update], controller: "tasks/people"
      resource :watch, only: %i[create destroy], controller: "tasks/watches"
    end

    # Every write the forum's pages (see routes/website_en.rb) make, and what
    # else they need that isn't a page visit.
    namespace :forum do
      get "threads/filter_counts" => "thread_filter_counts#show", as: :thread_filter_counts
      resources :threads, only: %i[index show create update destroy] do
        resources :posts, only: [:create], controller: "threads/posts"
        resource :watch, only: %i[create destroy], controller: "threads/watches"
        resource :unwatch, only: [:update], controller: "threads/unwatches"
        resource :resolution, only: %i[update destroy], controller: "threads/resolutions"
        resource :move, only: [:create], controller: "threads/moves"
        resource :reading, only: [:update], controller: "threads/readings"
        resources :views, only: [:create], controller: "threads/views"
      end

      resources :posts, only: %i[index update destroy] do
        resources :revisions, only: [:index], controller: "posts/revisions"
        resource :like, only: %i[create destroy], controller: "posts/likes"
        resource :report, only: [:create], controller: "posts/reports"
        resource :approval, only: [:create], controller: "posts/approvals"
      end

      resources :tracks, only: [:index], param: :slug do
        resources :exercises, only: [:index], controller: "tracks/exercises"
      end

      resources :categories, only: [:index] do
        resource :watch, only: %i[create destroy], controller: "categories/watches"
        resource :unwatch, only: [:update], controller: "categories/unwatches"
      end
      get "search" => "search#index"
      get "search/quick" => "quick_search#index", as: :quick_search

      resources :drafts, only: %i[update destroy], param: :key
      post "markdown/preview" => "markdown#preview"
      get "users/autocomplete" => "users#autocomplete"
    end

    namespace :payments do
      # resources :payments, only: [:create]
      resources :payment_intents, only: [:create] do
        member do
          patch :succeeded
          patch :failed
        end
      end
      resources :subscriptions, only: [] do
        member do
          patch :cancel
          patch :update_amount
        end

        get :current, on: :collection
      end
    end

    resource :settings, only: [:update] do
      patch :sudo_update
    end
    namespace :settings do
      resource :user_preferences, only: [:update] do
        patch :enable_solution_comments
        patch :disable_solution_comments
      end
      resource :communication_preferences, only: [:update]
      resource :language, only: [:update]

      resources :introducers, only: [], param: :slug do
        patch :hide, on: :member
      end

      resource :auth_token, only: [] do
        patch :reset
      end
    end

    resources :tracks, only: [], controller: "user_tracks", param: :slug do
      resources :solutions_for_mentoring, only: %i[index], controller: "tracks/solutions_for_mentoring"
      member do
        patch :activate_practice_mode
        patch :activate_learning_mode
        patch :reset
        patch :leave
      end
    end

    resources :tracks, only: %i[index show], param: :slug do
      patch 'activate_practice_mode' => "user_tracks#activate_practice_mode"
      patch 'deactivate_practice_mode' => "user_tracks#deactivate_practice_mode"

      resources :exercises, only: %i[index], controller: "exercises", param: :slug do
        member do
          patch :start
        end

        resources :export_solutions, only: [:index]
        resources :makers, only: [:index], controller: "exercises/makers"
        resources :community_solutions, only: [:index], controller: "community_solutions", param: :handle do
          resource :star, only: %i[create destroy], controller: "community_solution_stars"
          resources :comments, only: %i[index create update destroy], controller: "community_solution_comments", param: :uuid do
            patch :enable, on: :collection
            patch :disable, on: :collection
          end
        end
      end
      resources :concepts, only: [], param: :slug do
        resources :makers, only: [:index], controller: "concepts/makers"
      end
      resources :trophies, only: [:index], param: :uuid, controller: "tracks/trophies" do
        member do
          patch :reveal
        end
      end
    end

    get "/scratchpad/:category/:title" => "scratchpad_pages#show", as: :scratchpad_page
    patch "/scratchpad/:category/:title" => "scratchpad_pages#update"

    resources :favorites, only: %i[index]
    resources :bug_reports, only: %i[create]

    resources :notifications, only: [:index] do
      collection do
        patch :mark_all_as_read
        patch :mark_batch_as_read
        patch :mark_batch_as_unread
      end
    end

    resources :reputation, only: %i[index], param: :uuid do
      patch :mark_all_as_seen, on: :collection
      patch :mark_as_seen, on: :member
    end

    resources :badges, only: %i[index], param: :uuid do
      member do
        patch :reveal
      end
    end

    resources :profiles, only: [], param: :handle do
      get :summary, on: :member

      resources :testimonials, only: %i[index], controller: "profiles/testimonials", param: :uuid
      resources :solutions, only: [:index], controller: 'profiles/solutions'
      resources :contributions, only: [], controller: 'profiles/contributions' do
        collection do
          get :building
          get :maintaining
          get :authoring
          get :other
        end
      end
    end

    resources :contributors, only: [:index]

    resources :docs, only: [:index]

    resources :streaming_events, only: [:index]

    resources :solutions, only: %i[index show update], param: :uuid do
      member do
        get :diff

        patch :complete
        patch :publish
        patch :unpublish
        patch :published_iteration
        patch :sync
        patch :unlock_help
      end

      resource :assistant_conversation, only: %i[create], controller: "solutions/assistant_conversations" do
        post :user_messages
        post :assistant_messages
      end
      resource :assistant_context, only: %i[show], controller: "solutions/assistant_contexts"

      resources :submissions, only: %i[create], controller: "solutions/submissions", param: :uuid do
        resource :test_run, only: %i[show], controller: "solutions/submission_test_runs" do
          patch :cancel
        end
        resources :files, only: %i[index], controller: "solutions/submission_files"
      end

      resources :iterations, only: %i[create destroy], param: :uuid do
        get :automated_feedback, on: :member
        get :latest, on: :collection
        get :latest_status, on: :collection
      end
      resources :initial_files, only: %i[index], controller: "solutions/initial_files"
      resources :last_iteration_files, only: %i[index], controller: "solutions/last_iteration_files"

      resources :mentor_requests, only: %i[create update], controller: "solutions/mentor_requests", param: :uuid
      resources :discussions, only: %i[index create], controller: "solutions/mentor_discussions", param: :uuid do
        patch :finish, on: :member
        resources :posts, only: %i[index create update destroy], controller: "solutions/mentor_discussion_posts", param: :uuid
      end
    end

    # Private messages: a conversation for the list, the pages of messages,
    # the search for people to message and the writes behind the messages
    # pages (see ConversationsController).
    resources :conversations, only: %i[index show create] do
      get :recipients, on: :collection
      post "markdown/preview", on: :collection, to: "conversations/markdown#preview", as: :markdown_preview
      resources :messages, only: %i[index create update destroy], controller: "conversations/messages"
      resource :mute, only: %i[create destroy], controller: "conversations/mutes"
      resource :reading, only: %i[update], controller: "conversations/readings"
    end

    # The writes behind the moderation pages (see app/controllers/moderation).
    namespace :moderation do
      resources :items, only: [] do
        member do
          post :approve
          post :reject
          post :dismiss
        end
      end
      resources :users, only: %i[create], param: :handle do
        member do
          post :approve
          post :disable
          post :reverse
        end
      end
      resources :blocked_domains, only: %i[create destroy]
    end

    namespace :mentoring do
      resource :registration, only: %i[create], controller: 'registration'
      resource :tracks, only: %i[show update] do
        get :mentored
      end

      resources :representations, only: %i[update], param: :uuid do
        collection do
          get :with_feedback
          get :without_feedback
          get :admin
        end
      end

      resources :requests, only: %i[index], param: :uuid do
        collection do
          get :exercises
        end
        member do
          patch :lock
          patch :extend_lock
          patch :cancel
        end
      end

      resources :discussions, only: %i[index create], param: :uuid do
        member do
          patch :mark_as_nothing_to_do
          patch :finish
        end

        collection do
          get :tracks # TODO: Remove this
        end

        resources :posts, only: %i[index create update destroy], controller: "discussion_posts", param: :uuid
      end

      resources :testimonials, only: %i[index destroy], param: :uuid do
        member do
          patch :reveal
        end
      end

      resources :students, only: [:show], param: :handle do
        member do
          post :block
          delete :block, to: "students#unblock"
          post :favorite
          delete :favorite, to: "students#unfavorite"
        end
      end
    end

    namespace :impact do
      resources :testimonials, only: %i[index], param: :uuid
    end

    resources :community_videos, only: %i[index create] do
      get :lookup, on: :collection
    end

    resources :community_stories, only: %i[index]

    post "markdown/parse" => "markdown#parse", as: "parse_markdown"

    namespace :jiki do
      get :entitled_users, to: 'entitled_users#index'
      get 'user_status/:exercism_id', to: 'user_statuses#show', as: :user_status,
        constraints: { exercism_id: /\d+/ }
    end
  end

  namespace :oauth do
    get :userinfo, to: 'userinfo#show'
  end
end
get "api/(*url)", to: 'api/errors#render_404'
