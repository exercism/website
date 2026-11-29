# The base for every forum endpoint that returns or changes one user's data.
# These need a signed-in user and are never cached.
class API::Forum::BaseController < API::BaseController
  prepend_before_action :disable_caching!

  rescue_from ActiveRecord::RecordInvalid do |e|
    render_400(:failed_validations, errors: e.record.errors.as_json)
  end
  rescue_from ::Forum::ThreadClosedError, with: -> { render_403(:forum_thread_closed) }
  rescue_from ::Forum::PostNotInThreadError, with: -> { render_400(:forum_post_not_in_thread) }

  private
  def disable_caching!
    response.headers["Cache-Control"] = "private, no-store"
  end

  # A thread in a staff-only category is reported as missing to everyone
  # else, so that its existence stays private.
  def use_thread!(id = params[:thread_id])
    @thread = ::Forum::Thread.includes(:category).find_by(id:)
    render_404(:forum_thread_not_found) unless @thread&.visible_to?(current_user)
  end

  def use_post!
    @post = ::Forum::Post.includes(thread: :category).find_by(id: params[:post_id] || params[:id])
    render_404(:forum_post_not_found) unless @post&.thread&.visible_to?(current_user)
  end
end
