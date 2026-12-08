# A post with the thread it belongs to, for the JSON feeds that list posts from
# many threads: the posts feed and search. Deleted posts are placeholders for
# everyone but moderators (see Forum::SerializePost).
class Forum::SerializeFeedPost
  include Mandate

  initialize_with :post, :viewer

  def call
    Forum::SerializePost.(post, viewer).merge(thread: serialize_thread)
  end

  private
  def serialize_thread
    thread = post.thread
    category = thread.category

    {
      id: thread.id,
      title: thread.title,
      slug: thread.slug,
      category: serialize_category(category),
      track_slug: thread.track&.slug,
      exercise_slug: thread.exercise&.slug,
      is_closed: thread.closed?,
      is_pinned: thread.pinned?,
      is_deleted: thread.deleted?,
      url: Exercism::Routes.forum_thread_url(thread.slug, thread)
    }
  end

  def serialize_category(category)
    {
      id: category.key,
      slug: category.slug,
      path: category.path_slug,
      name: category.name,
      parent: category.parent && {
        id: category.parent.key, slug: category.parent.slug, path: category.parent.path_slug, name: category.parent.name
      }
    }
  end
end
