class API::Forum::Threads::ReadingsController < API::Forum::BaseController
  # Users who haven't onboarded can read the forum and like posts.
  skip_before_action :ensure_onboarded!
  before_action :use_thread!

  def show
    reading = @thread.readings.find_by(user: current_user)
    render json: { last_read_post_number: reading&.last_read_post_number || 0 }
  end

  def update
    reading = ::Forum::Thread::UpdateReading.(@thread, current_user, number_param(:post_number, min: 0))
    render json: { last_read_post_number: reading.last_read_post_number }
  end
end
