class Forum::SerializePost
  include Mandate

  initialize_with :post

  def call
    {
      id: post.id,
      thread_id: post.thread_id,
      number: post.number,
      author: Forum::SerializeAuthor.(post.user),
      reply_to_post_number: reply_to_post_number,
      content_markdown: post.content_markdown,
      content_html: post.content_html,
      likes_count: post.likes_count,
      revisions_count: post.revisions_count,
      is_solution: post.solution?,
      created_at: post.created_at.iso8601,
      edited_at: post.edited_at&.iso8601,
      is_deleted: post.deleted?
    }
  end

  private
  # A reply to a deleted post shows no link to it.
  def reply_to_post_number
    reply_to = post.reply_to_post
    reply_to&.deleted? ? nil : reply_to&.number
  end
end
