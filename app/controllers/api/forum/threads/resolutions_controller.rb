class API::Forum::Threads::ResolutionsController < API::Forum::BaseController
  before_action :use_thread!
  before_action :ensure_can_mark_resolution!
  rate_limit_for_user :forum_resolutions, max: 10, within: 1.minute

  # The posts in the response are the ones whose resolution flag changed.
  def update
    post = @thread.posts.not_deleted.find_by(id: params[:post_id])
    return render_400(:forum_post_not_in_thread) if post.nil?
    return render_400(:forum_post_pending_moderation) unless post.shown_to_others?

    previous = @thread.resolution_post
    ::Forum::Thread::MarkResolution.(@thread, post, current_user)
    render_changed([previous, post])
  end

  def destroy
    previous = @thread.resolution_post
    ::Forum::Thread::UnmarkResolution.(@thread)
    render_changed([previous])
  end

  private
  def ensure_can_mark_resolution!
    render_403(:forum_resolution_not_markable) unless @thread.resolution_markable_by?(current_user)
  end

  def render_changed(posts)
    render json: {
      thread: ::Forum::SerializeThread.(@thread.reload),
      posts: ::Forum::SerializePosts.(posts.compact.uniq.map(&:reload), current_user)
    }
  end
end
