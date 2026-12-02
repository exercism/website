class Forum::Threads::SolutionsController < Forum::BaseController
  before_action :authenticate_user!
  before_action :ensure_onboarded!
  before_action :use_thread!
  before_action :ensure_can_mark_solution!
  rate_limit_for_user :forum_solutions, max: 10, within: 1.minute

  def update
    post = @thread.posts.not_deleted.find_by(id: params[:post_id])
    return redirect_back_with_error!(:post_not_in_thread) if post.nil?

    Forum::Thread::MarkSolution.(@thread, post)
    redirect_back_or_to forum_thread_path(@thread.slug, @thread)
  end

  def destroy
    Forum::Thread::UnmarkSolution.(@thread)
    redirect_back_or_to forum_thread_path(@thread.slug, @thread)
  end

  private
  def ensure_can_mark_solution!
    redirect_back_with_error!(:solution_not_markable) unless @thread.solution_markable_by?(current_user)
  end
end
