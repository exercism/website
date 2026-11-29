# The front-end calls this with navigator.sendBeacon after a thread page
# loads. A signed-in visitor's view is already counted when their reading is
# recorded, so only signed-out visitors are counted here.
class API::Forum::Threads::ViewsController < API::Forum::PublicBaseController
  def create
    disable_caching!
    authenticate_user

    thread = ::Forum::Thread.includes(:category).find_by(id: params[:thread_id])
    return render_404(:forum_thread_not_found) unless thread&.visible_to?(current_user)

    ::Forum::Thread::RecordAnonymousView.(thread, Current.ip_address) unless user_signed_in?
    head :no_content
  end
end
