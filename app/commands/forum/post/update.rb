# Edits a post's content and keeps the version it replaces as a revision.
# People it mentions for the first time hear about it.
class Forum::Post::Update
  include Mandate

  initialize_with :post, :user, :content_markdown

  def call
    return post unless update_content!

    Moderation::Moderate.(post, edited: true)
    post.copy_remote_images_later
    post.fetch_link_titles_later
    Forum::Post::NotifyMentionedUsers.defer(post)
    Forum::Thread::NotifyReaders.(post.thread, lists: false)
    post
  end

  private
  # The lock reloads the post, so two edits that arrive together each keep
  # the version they replace. Returns whether the content changed.
  def update_content!
    post.with_lock do
      raise Forum::PostDeletedError if post.deleted?
      next false if content_markdown == post.content_markdown

      post.revisions.create!(user:, number: post.revisions_count + 1, content_markdown: post.content_markdown)
      post.update!(content_markdown:, edited_at: Time.current, revisions_count: post.revisions_count + 1)
    end
  end
end
