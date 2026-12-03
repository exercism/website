class Forum::ThreadsController < Forum::BaseController
  before_action :authenticate_user!, only: :new
  before_action :ensure_onboarded!, only: :new

  before_action -> { use_thread!(params[:id]) }, only: :show
  before_action :redirect_to_canonical_slug!, only: :show
  before_action :cache_public_page!, only: :show
  inertia_ssr! only: :show

  def show
    render_inertia "Forum/Threads/Show", props: {
      meta: forum_meta(@thread.title, canonical_path: forum_thread_path(@thread.slug, @thread)),
      thread: -> { Forum::SerializeThread.(@thread) },
      posts: -> { serialize_posts },
      viewer_state: -> { Forum::SerializeThreadViewerState.(@thread, posts, current_user) },
      parent_category: -> { @thread.category.parent && Forum::SerializeCategory.(@thread.category.parent) },
      post_number: params[:post_number]&.to_i,
      reply_draft: InertiaRails.optional { reply_draft }
    }
  end

  def new
    render_inertia "Forum/Threads/New", props: {
      meta: forum_meta("New thread"),
      **new_thread_props,
      initial_category_id: params[:category].presence&.to_i
    }
  end

  private
  # The slug is only there for people. Old and mistyped ones go to the real one.
  def redirect_to_canonical_slug!
    return if params[:slug] == @thread.slug

    redirect_to [forum_thread_path(@thread.slug, @thread), params[:post_number]].compact.join("/"), status: :moved_permanently
  end

  def serialize_posts
    SerializePaginatedCollection.(posts, serializer: Forum::SerializePosts, serializer_args: [current_user],
      meta: { per_page: Forum::Post::PER_PAGE })
  end

  memoize
  def posts = Forum::Post::RetrieveForThread.(@thread, page: params[:page], post_number: params[:post_number])
end
