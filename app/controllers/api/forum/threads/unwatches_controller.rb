# Muting a thread from the modal that a forum email's Unwatch link opens on
# the thread page (see Inertia::Forum::Thread). The person may not be signed
# in, so the token from the email says who they are, and it must name this
# thread.
class API::Forum::Threads::UnwatchesController < API::Forum::BaseController
  skip_before_action :authenticate_user!
  skip_before_action :ensure_onboarded!
  before_action :use_unwatch_token!

  def update
    ::Forum::Thread::Unwatch.(@token.thread, @token.user)
    render json: { is_watching: false, watchers_count: @token.thread.reload.watchers_count }
  end

  private
  def use_unwatch_token!
    @token = ::Forum::UnwatchToken.read(params[:token])
    render_404(:forum_unwatch_token_invalid) unless @token&.thread&.id == params[:thread_id].to_i
  end
end
