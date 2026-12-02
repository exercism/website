# Pages that exist in English only.

##############
# Challenges #
##############
resources :challenges, only: [:show] do
  post :start, on: :member
  get :implementation_status, on: :member
  get "implementation_status/:track_slug" => "challenges#track_implementation_status", on: :member, as: :track_implementation_status
end

#########
# Forum #
#########
namespace :forum do
  root to: "home#index"
  get "search" => "search#index", as: :search
  get "tag/:tag" => "tags#show", as: :tag, format: false, constraints: { tag: %r{[^/]+} }
  get "c/:slug" => "categories#show", as: :category
  get "c/:slug/:subslug" => "categories#show", as: :subcategory

  get "new" => "threads#new", as: :new_thread
  resources :threads, only: [:create] do
    resources :posts, only: [:create]
    resource :solution, only: %i[update destroy], controller: "threads/solutions"
  end
  # forum_thread is the thread page's name, so this route needs its own.
  delete "threads/:id" => "threads#destroy", as: :destroy_thread
  resources :posts, only: %i[update destroy]

  # The ids are numeric, so a post number never matches "reply".
  scope "t/:slug/:id", constraints: { id: /\d+/, post_number: /\d+/ } do
    get "/" => "threads#show", as: :thread
    get "reply" => "posts#new", as: :new_thread_reply
    get ":post_number" => "threads#show", as: :thread_post
  end
end
