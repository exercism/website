class API::Forum::Threads::PostsController < API::Forum::BaseController
  before_action :use_thread!
  rate_limit_for_user :forum_posts, max: 20, within: 10.minutes
  rate_limit_for_user :forum_posts_burst, max: 5, within: 1.minute

  # The thread comes back for its new counts and last post, and the viewer's
  # state for what the writer can now do with their new post.
  def create
    reply_to_post = ::Forum::Post.find_by(id: number_param(:reply_to_post_id)) if params[:reply_to_post_id].present?
    post = ::Forum::Post::Create.(@thread, current_user, string_param(:content_markdown), reply_to_post:)
    thread = @thread.reload

    render json: {
      post: ::Forum::SerializePost.(post, current_user),
      thread: ::Forum::SerializeThread.(thread),
      viewer_state: ::Forum::SerializeThreadViewerState.(thread, [post], current_user)
    }, status: :created
  end
end
