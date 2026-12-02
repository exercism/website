class Forum::PostsController < Forum::BaseController
  before_action :authenticate_user!
  before_action :ensure_onboarded!
  before_action -> { use_thread!(params[:id]) }, only: :new
  before_action :use_thread!, only: :create
  before_action :use_post!, only: %i[update destroy]
  rate_limit_for_user :forum_posts, max: 20, within: 10.minutes, only: :create
  rate_limit_for_user :forum_posts_burst, max: 5, within: 1.minute, only: :create
  rate_limit_for_user :forum_edits, max: 5, within: 1.minute, only: :update
  rate_limit_for_user :forum_deletes, max: 10, within: 1.minute, only: :destroy

  def new
    reply_to = @thread.posts.not_deleted.includes(:user).find_by(number: params[:to]) if params[:to].present?

    render inertia: "Forum/Posts/New", props: {
      thread: Forum::SerializeThread.(@thread),
      reply_to: reply_to && { id: reply_to.id, number: reply_to.number, handle: reply_to.user.handle },
      draft: reply_draft
    }
  end

  def create
    reply_to_post = Forum::Post.find_by(id: params[:reply_to_post_id]) if params[:reply_to_post_id].present?
    post = Forum::Post::Create.(@thread, current_user, params[:content_markdown], reply_to_post:)

    redirect_to forum_thread_post_path(@thread.slug, @thread, post.number)
  end

  def update
    return redirect_back_with_error!(:post_not_editable) unless @post.editable_by?(current_user)

    Forum::Post::Update.(@post, current_user, params[:content_markdown])
    redirect_back_or_to forum_thread_post_path(@post.thread.slug, @post.thread, @post.number)
  end

  # Deleting the opening post deletes the thread. Either way, the author
  # goes back to the thread, which now shows what they deleted as deleted.
  def destroy
    return redirect_back_with_error!(:post_not_deletable) unless @post.deletable_by?(current_user)

    Forum::Post::Delete.(@post)
    redirect_back_or_to forum_thread_post_path(@post.thread.slug, @post.thread, @post.number)
  end

  private
  def use_post!
    @post = Forum::Post.includes(thread: :category).find_by(id: params[:id])
    render_404 unless @post&.visible_to?(current_user)
  end
end
