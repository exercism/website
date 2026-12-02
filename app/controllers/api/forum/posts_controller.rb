class API::Forum::PostsController < API::Forum::BaseController
  before_action :use_post!
  rate_limit_for_user :forum_edits, max: 5, within: 1.minute, only: :update
  rate_limit_for_user :forum_deletes, max: 10, within: 1.minute, only: :destroy

  def update
    return render_403(:forum_post_not_editable) unless @post.editable_by?(current_user)

    post = ::Forum::Post::Update.(@post, current_user, params[:content_markdown])
    render json: { post: ::Forum::SerializePost.(post, current_user) }
  end

  # A deleted reply stays in its place, so the response has it as the
  # placeholder the thread page shows. The thread comes back for its counts and
  # last post. Deleting the opening post deletes the thread, and then the
  # response is only the thread.
  def destroy
    return delete_thread!(@post.thread) if @post.number == 1
    return render_403(:forum_post_not_deletable) unless @post.deletable_by?(current_user)

    ::Forum::Post::Delete.(@post)
    render json: {
      post: ::Forum::SerializePost.(@post.reload, current_user),
      thread: ::Forum::SerializeThread.(@post.thread)
    }
  end
end
