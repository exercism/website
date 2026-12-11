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
  # that time, and pages in the same way. `since=latest` returns no posts, and
  # `meta.next_since` is the newest post the feed would return now.
  def index
    if params[:since] == "latest"
      return render json: { posts: [], meta: { next_since: ::Forum::Post::RetrieveLatestFeedId.(current_user), has_more: false } }
    end

    edited_since = parse_time(params[:edited_since])
    return render_400(:forum_invalid_time) if params[:edited_since].present? && edited_since.nil?

    feed = ->(since, limit) { ::Forum::Post::RetrieveFeed.(current_user, since:, edited_since:, limit:) }
    posts = feed.(since, number_param(:limit) || ::Forum::Post::RetrieveFeed::MAX_LIMIT).to_a
    last_id = posts.last&.id

    render json: {
      posts: ::Forum::SerializeFeedPosts.(posts, current_user),
      meta: { next_since: last_id || since, has_more: last_id.present? && feed.(last_id, 1).exists? }
    }
  end

  def update
    return render_403(:forum_post_not_editable) unless @post.editable_by?(current_user)

    post = ::Forum::Post::Update.(@post, current_user, string_param(:content_markdown))
    # The thread comes back too, because the post may be its answer, which the
    # thread's answer box quotes.
    render json: { post: ::Forum::SerializePost.(post, current_user), thread: ::Forum::SerializeThread.(post.thread.reload) }
  end

  # Deleting a reply removes it, and the thread comes back for its counts, last
  # post and answer. If its author deletes the opening post after someone else
  # has replied, the post comes back too, with its content gone. Otherwise deleting
  # the opening post deletes the thread (see Forum::Post::Delete).
  def destroy
    return render_403(:forum_post_not_deletable) unless @post.deletable_by?(current_user)

    # The thread as it was, in case the delete takes the thread with it.
    thread_before = ::Forum::SerializeThread.(@post.thread)
    case ::Forum::Post::Delete.(@post, actor: current_user)
    when :thread_deleted
      render json: { thread: thread_before, post: nil, is_thread_deleted: true }
    when :opening_post_cleared
      render json: { thread: serialized_thread, post: ::Forum::SerializePost.(@post.reload, current_user), is_thread_deleted: false }
    else
      render json: { thread: serialized_thread, post: nil, is_thread_deleted: false }
    end
  end

  private
  def serialized_thread = ::Forum::SerializeThread.(@post.thread.reload)
  def since = number_param(:since, min: 0, max: MAX_BIGINT)

  def parse_time(string)
    Time.iso8601(string.to_s) if string.present?
  rescue ArgumentError
    nil
  end
end
