# The forum's RSS feeds. Each page that lists threads or posts has one at its
# own URL with .rss on the end, and takes the page's filters, so
# /forum/programming/ruby.rss?status=unresolved lists the newest unresolved
# threads about Ruby. /forum/posts.rss lists the newest posts across the forum.
#
# A feed reader has no session, so a feed shows what a signed-out visitor sees.
# With ?token=, the user's API token, it shows what that user sees. The token
# also allows the personal filters, and watching=true, which narrows the feed to
# the threads and lists the user watches. An unknown token is a 401.
class Forum::FeedsController < Forum::BaseController
  skip_before_action :ensure_forum_available!
  before_action :authenticate_feed_user!
  before_action :ensure_forum_available!
  before_action -> { head :unauthorized if watched? && user.nil? }
  before_action :cache_public_feed!
  # As for the blog's feed, so that browsers show the feed and don't download it.
  before_action { headers["Content-Disposition"] = "inline" }

  def threads
    list = resolve_list
    return render_404 unless list

    page = Inertia::Forum::Threads.new(user, **list, order: :latest, page: 1, mine:, status:, filter:)
    @title = page.title
    @description = page.description
    @link = forum_category_url(list[:category], track: list[:track], exercise: list[:exercise], language: list[:locale])
    @threads = Forum::Thread::RetrieveForFeed.(user, { **list, mine:, status:, filter:, watched: watched? })
  end

  def thread
    thread = Forum::Thread.find_by(id: params[:id])
    return render_404 unless thread&.visible_to?(user)

    @title = t("forum.title", heading: thread.title_text)
    @description = t("forum.threads.index.meta_description")
    @link = forum_thread_url(thread.slug, thread)
    @posts = Forum::Post::RetrieveForFeed.(user, thread:, watched: watched?)
    render :posts
  end

  def posts
    @title = t("forum.title", heading: t("forum.name"))
    @description = t("forum.threads.index.meta_description")
    @link = forum_root_url
    @posts = Forum::Post::RetrieveForFeed.(user, watched: watched?)
  end

  private
  # Feeds belong to the token's user, never to the browser's session.
  memoize
  def user = User::AuthToken.active.find_by(token: string_param(:token))&.user

  def authenticate_feed_user!
    head :unauthorized if params.key?(:token) && user.nil?
  end

  def ensure_forum_available!
    render_404 unless ::Forum.available_to?(user)
  end

  # Without a token, a feed is the same for everyone.
  def cache_public_feed!
    cache_public_action!(edge_ttl: 10.minutes) unless params.key?(:token)
  end

  def render_404 = head(:not_found)

  # The list in the path, as the thread list reads it (see
  # Forum::ThreadsController#use_list!), or nil if there isn't one.
  def resolve_list
    return { category: nil, track: nil, exercise: nil, locale: nil } if params[:category].blank?

    list = Forum::ResolveListPath.(params.values_at(:category, :first, :second, :third).compact)
    return unless list&.category&.visible_to?(user)

    { category: list.category, track: list.track, exercise: list.exercise, locale: list.locale }
  end

  def mine = string_param(:mine).to_s.split(",").uniq & Forum::Thread::Filter::MINE
  def status = Forum::Thread::Filter.normalize_status(string_param(:status))
  def filter = string_param(:filter).presence_in(Forum::Thread::Filter::PERSONAL_FILTERS)
  def watched? = string_param(:watching) == "true"
end
