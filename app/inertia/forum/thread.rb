# A thread and one page of its posts (pages/Forum/Threads/Show.tsx)
#
# Each page of posts has its own canonical URL, such as /forum/t/<slug>/<id>?page=2,
# so search engines index the posts on every page. A post's URL names the page
# that holds the post.
#
# The page keeps itself up to date while it is open (see
# Forum::Thread::NotifyReaders). post_number isn't live, as it scrolls the page.
class Inertia::Forum::Thread < Inertia::Forum::Page
  component "Forum/Threads/Show"
  access :public
  canonical_url { posts.current_page > 1 ? "#{thread_url}?page=#{posts.current_page}" : thread_url }

  # post_number is the post the URL points at, if any. The page holding it is
  # shown, and the browser scrolls to it. unwatch_token comes from the Unwatch
  # link in a forum email.
  def initialize(user, thread, page:, post_number:, unwatch_token: nil)
    super(user)

    @thread = thread
    @page = page
    @post_number = post_number
    @unwatch_token = unwatch_token
  end

  def props
    {
      **super,
      thread: live(thread) { ::Forum::SerializeThread.(thread) },
      posts: live(thread) { serialize_posts },
      viewerState: live(thread) { ::Forum::SerializeThreadViewerState.(thread, posts, user) },
      moderation: live(thread) { moderation_props },
      post_number: post_number&.to_i,
      unwatch: computed { unwatch_props },
      reply_draft: optional { ::Forum::SerializeDraft.(::Forum::Draft.find_by(user:, key: ::Forum::Draft.reply_key(thread))) }
    }
  end

  # The trail to the thread for search engines: the forum, the category, its
  # area, the track and the exercise (or the language), each with its list's URL.
  def structured_data
    {
      "@context": "https://schema.org",
      "@type": "BreadcrumbList",
      itemListElement: breadcrumbs.each_with_index.map do |(name, url), index|
        { "@type": "ListItem", position: index + 1, name:, item: url }
      end
    }
  end

  private
  attr_reader :thread, :page, :post_number, :unwatch_token

  def breadcrumbs
    [[t("forum.name"), helpers.forum_root_url], *category_crumbs, *track_crumbs, *locale_crumbs, [thread.title_text, thread_url]]
  end

  def category_crumbs = [thread.category.parent, thread.category].compact.map { |c| [c.name, helpers.forum_category_url(c)] }

  # A track only has its own list in a category about tracks.
  def track_crumbs
    category = thread.category
    return [] unless thread.track && category.track_specific?

    track = [thread.track.title, helpers.forum_category_url(category, track: thread.track)]
    return [track] unless thread.exercise

    [track, [thread.exercise.title, helpers.forum_category_url(category, track: thread.track, exercise: thread.exercise)]]
  end

  def locale_crumbs
    return [] unless thread.locale && thread.category.locale_specific?

    [[::Forum.locale_name(thread.locale), helpers.forum_category_url(thread.category, language: thread.locale)]]
  end

  def heading = thread.title_text

  def thread_url = "#{helpers.request.base_url}#{helpers.forum_thread_path(thread.slug, thread)}"

  # What a moderator needs to change where a thread belongs, and the posts
  # they have to decide on. Everyone else gets nil. The track picker fetches
  # its tracks itself.
  def moderation_props
    return nil unless ::Forum.moderator?(user)

    { categories: visible_categories, posts_to_check: ::Forum::Thread::RetrievePostNumbersToCheck.(thread) }
  end

  # The Unwatch link in a forum email opens the thread, and the page asks the
  # reader to confirm, because mail scanners open links but never press
  # buttons. The link works without signing in, so the token says who it is
  # for. If the email was about a new thread, the token names the category (and
  # the part of it they watch), and the modal offers to stop watching it. The buttons send the token to
  # the API, which checks it again.
  def unwatch_props
    return nil if unwatch_token.nil?

    read = ::Forum::UnwatchToken.read(unwatch_token)
    return { is_valid: false } unless read&.thread&.id == thread.id

    category = read.category
    {
      is_valid: true,
      token: unwatch_token,
      category: category && { id: category.key, name: ::Forum::CategoryWatch.new(category:, **read.filter).list_name },
      is_viewer: user.present? && user.id == read.user.id
    }
  end

  def serialize_posts
    SerializePaginatedCollection.(posts, serializer: ::Forum::SerializePosts, serializer_args: [user],
      meta: { per_page: ::Forum::Post::PER_PAGE })
  end

  memoize
  def posts = ::Forum::Post::RetrieveForThread.(thread, user:, page:, post_number:)
end
