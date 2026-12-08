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
  get "new" => "threads#new", as: :new_thread

  # The ids are numeric, so a post number never matches "reply".
  scope "t/:slug/:id", constraints: { id: /\d+/, post_number: /\d+/ } do
    get "/" => "threads#show", as: :thread
    get "reply" => "posts#new", as: :new_thread_reply
    get ":post_number" => "threads#show", as: :thread_post
  end

  # The lists' old URLs, which redirect to the ones below.
  get "c/:slug(/:subslug)" => "threads#redirect_old_list", format: false

  # A list's URL with a category's old slug (see Forum::FORMER_CATEGORY_SLUGS).
  get ":category(/*rest)" => "threads#redirect_former_slug", format: false,
    constraints: { category: Regexp.union(Forum::FORMER_CATEGORY_SLUGS.keys) }

  # A thread list: /forum/<category>[/<area>][/<track or general>[/<exercise>]].
  # The routes above take the words in Forum::RESERVED_CATEGORY_SLUGS, and
  # Forum::ResolveListPath works out what each part is. Build these URLs with
  # forum_category_path.
  get ":category(/:first(/:second(/:third)))" => "threads#index", as: :list, format: false
end

# The URL of a category's thread list, with its track and exercise, such as
# forum_category_path(category, track:, exercise:, order: "top"). Without a
# category it is the list of all threads.
direct :forum_category do |category, options = {}|
  options = options.symbolize_keys
  segments = Forum.list_path_segments(category, track: options.delete(:track), exercise: options.delete(:exercise))
  route = segments.any? ? "forum_list" : "forum_root"
  { use_route: route, **%i[category first second third].zip(segments).to_h, **options }
end
