class API::Forum::Threads::ReadingsController < API::Forum::BaseController
  before_action :use_thread!

  def update
    reading = ::Forum::Thread::UpdateReading.(@thread, current_user, params[:post_number])
    render json: { last_read_post_number: reading.last_read_post_number }
  end
end
