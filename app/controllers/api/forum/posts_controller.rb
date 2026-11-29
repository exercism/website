class API::Forum::PostsController < API::Forum::BaseController
  before_action :use_post!

  def update
    return render_403(:forum_post_not_editable) unless @post.editable_by?(current_user)

    post = ::Forum::Post::Update.(@post, current_user, params[:content_markdown])
    render json: { post: ::Forum::SerializePost.(post) }
  end
end
