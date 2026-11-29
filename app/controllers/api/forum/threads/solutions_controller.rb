class API::Forum::Threads::SolutionsController < API::Forum::BaseController
  before_action :use_thread!
  before_action :ensure_can_mark_solution!

  def update
    post = @thread.posts.find_by(id: params[:post_id])
    return render_404(:forum_post_not_found) if post.nil?

    ::Forum::Thread::MarkSolution.(@thread, post)
    render json: { thread: ::Forum::SerializeThread.(@thread.reload) }
  end

  def destroy
    ::Forum::Thread::UnmarkSolution.(@thread)
    render json: { thread: ::Forum::SerializeThread.(@thread.reload) }
  end

  private
  def ensure_can_mark_solution!
    render_403(:forum_solution_not_markable) unless @thread.solution_markable_by?(current_user)
  end
end
