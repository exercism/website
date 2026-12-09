class API::Forum::PostsController < API::Forum::BaseController
  # Reading the feed needs a signed-in user but not an onboarded one, because
  # it changes nothing.
  skip_before_action :ensure_onboarded!, only: :index
  before_action :use_post!, except: :index
  rate_limit_for_user :forum_edits, max: 5, within: 1.minute, only: :update
  rate_limit_for_user :forum_deletes, max: 10, within: 1.minute, only: :destroy

  # The posts feed for the forum's automation. It returns the posts with an id
  # greater than `since`, oldest first, in the threads the user can see.
  # `meta.next_since` is the last id returned. The caller passes it as `since`
  # to get the next page, and `meta.has_more` says whether there is one.
  # `edited_since` (an ISO 8601 time) limits the feed to posts edited after
  # that time, and pages in the same way.
  def index
    edited_since = parse_time(params[:edited_since])
    return render_400(:forum_invalid_time) if params[:edited_since].present? && edited_since.nil?

    feed = ->(since, limit) { ::Forum::Post::RetrieveFeed.(current_user, since:, edited_since:, limit:) }
    posts = feed.(params[:since], params[:limit] || ::Forum::Post::RetrieveFeed::MAX_LIMIT).to_a
    last_id = posts.last&.id

    render json: {
      posts: ::Forum::SerializeFeedPosts.(posts, current_user),
      meta: { next_since: last_id || params[:since]&.to_i, has_more: last_id.present? && feed.(last_id, 1).exists? }
    }
  end

  def update
    return render_403(:forum_post_not_editable) unless @post.editable_by?(current_user)

    post = ::Forum::Post::Update.(@post, current_user, params[:content_markdown])
    # The thread comes back too, because the post may be its answer, which the
    # thread's answer box quotes.
    render json: { post: ::Forum::SerializePost.(post, current_user), thread: ::Forum::SerializeThread.(post.thread.reload) }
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

  private
  def parse_time(string)
    Time.iso8601(string.to_s) if string.present?
  rescue ArgumentError
    nil
  end
end
