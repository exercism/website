class API::Forum::Threads::SolutionsController < API::Forum::BaseController
  before_action :use_thread!
  before_action :ensure_can_mark_solution!
  rate_limit_for_user :forum_solutions, max: 10, within: 1.minute

  # The posts in the response are the ones whose solution flag changed.
  def update
    post = @thread.posts.not_deleted.find_by(id: params[:post_id])
    return render_400(:forum_post_not_in_thread) if post.nil?

    previous = @thread.solution_post
    ::Forum::Thread::MarkSolution.(@thread, post)
    render_changed([previous, post])
  end

  def destroy
    previous = @thread.solution_post
    ::Forum::Thread::UnmarkSolution.(@thread)
    render_changed([previous])
  end

  private
  def ensure_can_mark_solution!
    render_403(:forum_solution_not_markable) unless @thread.solution_markable_by?(current_user)
  end

  def render_changed(posts)
    render json: {
      thread: ::Forum::SerializeThread.(@thread.reload),
      posts: ::Forum::SerializePosts.(posts.compact.uniq.map(&:reload), current_user)
    }
  end
end
