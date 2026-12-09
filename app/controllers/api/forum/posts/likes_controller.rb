class API::Forum::Posts::LikesController < API::Forum::BaseController
  # Users who haven't onboarded can read the forum and like posts.
  skip_before_action :ensure_onboarded!
  before_action :use_post!
  # Staff can see what was deleted, but nobody can like it.
  before_action -> { render_404(:forum_post_not_found) if @post.deleted? || @post.thread.deleted? }
  # Nobody can like a post that others can't see as normal, such as one pending moderation.
  before_action -> { render_400(:forum_post_pending_moderation) unless @post.shown_to_others? }, only: :create

  def create
    return render_403(:forum_own_post_not_likeable) if @post.user_id == current_user.id

    post = ::Forum::Post::Like.(@post, current_user)
    render json: { post_id: post.id, likes_count: post.likes_count, is_liked: true }
  end

  def destroy
    post = ::Forum::Post::Unlike.(@post, current_user)
    render json: { post_id: post.id, likes_count: post.likes_count, is_liked: false }
  end
end
