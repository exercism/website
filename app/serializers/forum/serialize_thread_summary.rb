# A thread as it appears in a list.
class Forum::SerializeThreadSummary
  include Mandate

  initialize_with :thread

  def call
    {
      id: thread.id,
      slug: thread.slug,
      title: thread.title,
      category: serialize_category,
      track: thread.track && { slug: thread.track.slug, title: thread.track.title },
      exercise: thread.exercise && { slug: thread.exercise.slug, title: thread.exercise.title },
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

  private
  # A subcategory comes with its parent, so a thread can be labelled
  # "Building Exercism > Website".
  def serialize_category
    category = thread.category
    {
      id: category.key,
      slug: category.slug,
      path: category.path_slug,
      name: category.name,
      is_track_specific: category.track_specific?,
      parent: category.parent && { id: category.parent.key, slug: category.parent.slug, path: category.parent.path_slug,
                                   name: category.parent.name }
    }
  end
end
