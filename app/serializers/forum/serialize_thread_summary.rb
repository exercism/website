# A thread as it appears in a list.
class Forum::SerializeThreadSummary
  include Mandate

  initialize_with :thread

  def call
    {
      id: thread.id,
      slug: thread.slug,
      title: thread.title,
      category: Forum::SerializeCategoryLabel.(thread.category).merge(is_track_specific: thread.category.track_specific?),
      track: thread.track && { slug: thread.track.slug, title: thread.track.title },
      exercise: thread.exercise && { slug: thread.exercise.slug, title: thread.exercise.title },
      author: thread.first_post_pending_moderation? ? nil : Forum::SerializeAuthor.(thread.user),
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
        self: Exercism::Routes.forum_thread_path(thread.slug, thread)
      }
    }
  end
end
