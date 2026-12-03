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
  root to: "threads#index"
  get "search" => "search#index", as: :search
  get "c/:slug" => "threads#index", as: :category
  get "c/:slug/:subslug" => "threads#index", as: :subcategory

  get "new" => "threads#new", as: :new_thread

  # The ids are numeric, so a post number never matches "reply".
  scope "t/:slug/:id", constraints: { id: /\d+/, post_number: /\d+/ } do
    get "/" => "threads#show", as: :thread
    get "reply" => "posts#new", as: :new_thread_reply
    get ":post_number" => "threads#show", as: :thread_post
  end
end
