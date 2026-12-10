# A post with the thread it belongs to, for the JSON feeds that list posts from
# many threads: the posts feed and search. Deleted posts are placeholders for
# everyone but moderators (see Forum::SerializePost).
class Forum::SerializeFeedPost
  include Mandate

  initialize_with :post, :viewer, review_item_ids: nil

  def call
    Forum::SerializePost.(post, viewer, review_item_ids:).merge(thread: serialize_thread)
  end

  private
  def serialize_thread
    thread = post.thread
    {
      id: thread.id,
      title: thread.title,
      slug: thread.slug,
      category: Forum::SerializeCategoryLabel.(thread.category),
      track_slug: thread.track&.slug,
      track_icon_url: thread.track&.icon_url,
      exercise_slug: thread.exercise&.slug,
      exercise_icon_url: thread.exercise&.icon_url,
      is_locked: thread.locked?,
      is_pinned: thread.pinned?,
      is_deleted: thread.deleted?,
      url: Exercism::Routes.forum_thread_url(thread.slug, thread)
    }
  end
end
