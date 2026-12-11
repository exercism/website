# The thread page calls this with navigator.sendBeacon, because its HTML is
# cached for signed-out visitors. A signed-in visitor's view is already counted
# when their reading is recorded, so only signed-out visitors are counted here.
class API::Forum::Threads::ViewsController < API::Forum::BaseController
  skip_before_action :authenticate_user!
  skip_before_action :rate_limit_for_user!
  skip_before_action :ensure_onboarded!
  before_action :authenticate_user
  before_action :use_thread!

  def create
    ::Forum::Thread::RecordAnonymousView.(@thread, Current.ip_address) unless user_signed_in?
    head :no_content
  end
end
