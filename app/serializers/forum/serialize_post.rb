# A deleted reply stays in its place as a placeholder. Only moderators get what it
# said, and who wrote it.
class Forum::SerializePost
  include Mandate

  initialize_with :post, :viewer

  def call
    return placeholder if post.deleted? && !Forum.moderator?(viewer)

    {
      id: post.id,
      thread_id: post.thread_id,
      number: post.number,
      author: Forum::SerializeAuthor.(post.user),
      reply_to_post_number: post.reply_to_post&.number,
      content_markdown: post.content_markdown,
      content_html: post.content_html,
      likes_count: post.likes_count,
      revisions_count: post.revisions_count,
      is_resolution: post.resolution?,
      created_at: post.created_at.iso8601,
      edited_at: post.edited_at&.iso8601,
      is_deleted: post.deleted?
    }
  end

  private
  def placeholder
    {
      id: post.id,
      thread_id: post.thread_id,
      number: post.number,
      author: nil,
      reply_to_post_number: nil,
      content_markdown: "",
      content_html: "",
      likes_count: 0,
      revisions_count: 0,
      is_resolution: false,
      created_at: post.created_at.iso8601,
      edited_at: nil,
      is_deleted: true
    }
  end
end
