# Watching a thread, and muting it. See Forum::ThreadWatch.
class API::Forum::Threads::WatchesController < API::Forum::BaseController
  before_action :use_thread!

  def create
    ::Forum::Thread::Watch.(@thread, current_user)
    render json: { is_watching: true, watchers_count: @thread.reload.watchers_count }
  end

  def destroy
    ::Forum::Thread::Unwatch.(@thread, current_user)
    render json: { is_watching: false, watchers_count: @thread.reload.watchers_count }
  end
end
