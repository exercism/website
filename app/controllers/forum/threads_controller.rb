class Forum::ThreadsController < Forum::BaseController
  before_action :authenticate_user!, only: %i[new create destroy]
  before_action :ensure_onboarded!, only: %i[new create destroy]
  rate_limit_for_user :forum_threads, max: 5, within: 10.minutes, only: :create
  rate_limit_for_user :forum_deletes, max: 10, within: 1.minute, only: :destroy

  before_action -> { use_thread!(params[:id]) }, only: %i[show destroy]
  before_action :redirect_to_canonical_slug!, only: :show
  before_action :cache_public_page!, only: :show

  def show
    render inertia: "Forum/Threads/Show", props: {
      thread: -> { Forum::SerializeThread.(@thread) },
      posts: -> { SerializePaginatedCollection.(posts, serializer: Forum::SerializePosts) },
      viewer_state: -> { Forum::SerializeThreadViewerState.(@thread, posts, current_user) },
      parent_category: -> { @thread.category.parent && Forum::SerializeCategory.(@thread.category.parent) },
      post_number: params[:post_number]&.to_i,
      reply_draft: InertiaRails.optional { reply_draft }
    }
  end

  def new
    render inertia: "Forum/Threads/New", props: {
      **new_thread_props,
      initial_category_id: params[:category].presence&.to_i
    }
  end

  def create
    category = Forum::Category.visible_to(current_user).find_by(id: params[:category_id])
    return redirect_back_with_errors!({ category_id: t("forum.errors.category_not_found") }) if category.nil?

    thread = Forum::Thread::Create.(
      current_user, category, params[:title], params[:content_markdown], tag_names: params[:tag_names] || []
    )

    redirect_to forum_thread_path(thread.slug, thread)
  end

  # The author goes back to the thread, which now says it has been deleted.
  def destroy
    return redirect_back_with_error!(:thread_not_deletable) unless @thread.deletable_by?(current_user)

    Forum::Thread::Delete.(@thread)
    redirect_to forum_thread_path(@thread.slug, @thread)
  end

  private
  # The slug is only there for people. Old and mistyped ones go to the real one.
  def redirect_to_canonical_slug!
    return if params[:slug] == @thread.slug

    redirect_to [forum_thread_path(@thread.slug, @thread), params[:post_number]].compact.join("/"), status: :moved_permanently
  end

  memoize
  def posts = Forum::Post::RetrieveForThread.(@thread, current_user, page: params[:page], post_number: params[:post_number])
end
