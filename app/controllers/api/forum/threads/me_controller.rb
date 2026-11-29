# The signed-in user's view of one thread.
class API::Forum::Threads::MeController < API::Forum::BaseController
  # The forum's front-end makes several of these reads on every page, so they
  # share one allowance in place of the site-wide one.
  skip_before_action :rate_limit_for_user!
  rate_limit_for_user :forum_reads, max: 300, within: 1.minute
  # Users who haven't onboarded can read the forum and like posts.
  skip_before_action :ensure_onboarded!
  before_action :use_thread!

  def show
    post_ids = @thread.posts.pluck(:id)
    reading = ::Forum::ThreadReading.find_by(user: current_user, thread: @thread)

    render json: {
      liked_post_ids: ::Forum::Like.where(user: current_user, post_id: post_ids).pluck(:post_id),
      editable_post_ids: @thread.accepts_edits_from?(current_user) ? @thread.posts.where(user: current_user).pluck(:id) : [],
      can_mark_solution: @thread.solution_markable_by?(current_user),
      can_reply: !@thread.closed?,
      last_read_post_number: reading&.last_read_post_number
    }
  end
end
