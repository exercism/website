# A thread as it appears in a list.
class Forum::SerializeThreadSummary
  include Mandate

  initialize_with :thread

  def call
    {
      id: thread.id,
      slug: thread.slug,
      title: thread.title,
      category: {
        id: thread.category.id,
        slug: thread.category.slug,
        path: thread.category.path_slug,
        name: thread.category.name
      },
      tags: thread.tags.map(&:name),
      author: Forum::SerializeAuthor.(thread.user),
      last_poster: Forum::SerializeAuthor.(thread.last_post_user),
      posts_count: thread.posts_count,
      likes_count: thread.likes_count,
      views_count: thread.views_count,
      is_resolved: thread.resolved?,
      is_pinned: thread.pinned?,
      is_closed: thread.closed?,
      created_at: thread.created_at.iso8601,
      last_posted_at: thread.last_posted_at.iso8601,
      links: {
        self: "/forum/t/#{thread.slug}/#{thread.id}"
      }
    }
  end
end
