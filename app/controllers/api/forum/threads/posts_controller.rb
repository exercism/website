class API::Forum::Threads::PostsController < API::Forum::BaseController
  before_action :use_thread!

  def create
    reply_to_post = ::Forum::Post.find_by(id: params[:reply_to_post_id]) if params[:reply_to_post_id].present?
    post = ::Forum::Post::Create.(@thread, current_user, params[:content_markdown], reply_to_post:)

    render json: { post: ::Forum::SerializePost.(post) }, status: :created
  end
end
