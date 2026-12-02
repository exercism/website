# The base for the forum's JSON endpoints, which its pages call for things that
# aren't a page visit. They are never cached, and they need a signed-in user,
# apart from a post's edit history and the view beacon.
class API::Forum::BaseController < API::BaseController
  prepend_before_action :disable_caching!

  rescue_from ActiveRecord::RecordInvalid do |e|
    render_400(:failed_validations, errors: e.record.errors.as_json)
  end

  private
  def disable_caching!
    response.headers["Cache-Control"] = "private, no-store"
  end

  # A thread in a staff-only category is reported as missing to everyone
  # else, so that its existence stays private. So are deleted threads, and
  # what deleted posts said, to everyone but staff.
  def use_thread!
    @thread = ::Forum::Thread.includes(:category).find_by(id: params[:thread_id])
    render_404(:forum_thread_not_found) unless @thread&.visible_to?(current_user)
  end

  def use_post!
    @post = ::Forum::Post.includes(thread: :category).find_by(id: params[:post_id])
    render_404(:forum_post_not_found) unless @post&.content_visible_to?(current_user)
  end
end
