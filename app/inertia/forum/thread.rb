# A thread and one page of its posts (pages/Forum/Threads/Show.tsx)
class Inertia::Forum::Thread < Inertia::Forum::Page
  component "Forum/Threads/Show"
  access :public
  canonical_url { "#{helpers.request.base_url}#{helpers.forum_thread_path(thread.slug, thread)}" }

  # post_number is the post the URL points at, if any. The page holding it is
  # shown, and the browser scrolls to it.
  def initialize(user, thread, page:, post_number:)
    super(user)

    @thread = thread
    @page = page
    @post_number = post_number
  end

  def props
    {
      **super,
      thread: computed { ::Forum::SerializeThread.(thread) },
      posts: computed { serialize_posts },
      viewer_state: computed { ::Forum::SerializeThreadViewerState.(thread, posts, user) },
      participants: computed { ::Forum::SerializeThreadParticipants.(thread) },
      moderation: computed { moderation_props },
      post_number: post_number&.to_i,
      reply_draft: optional { ::Forum::SerializeDraft.(::Forum::Draft.find_by(user:, key: ::Forum::Draft.reply_key(thread))) }
    }
  end

  private
  attr_reader :thread, :page, :post_number

  def heading = thread.title

  # What a moderator needs to change where a thread belongs. Everyone else
  # gets nil.
  def moderation_props
    return nil unless ::Forum.moderator?(user)

    { categories: visible_categories, tracks: serialize_tracks }
  end

  def serialize_posts
    SerializePaginatedCollection.(posts, serializer: ::Forum::SerializePosts, serializer_args: [user],
      meta: { per_page: ::Forum::Post::PER_PAGE })
  end

  memoize
  def posts = ::Forum::Post::RetrieveForThread.(thread, page:, post_number:)
end
