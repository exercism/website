# Edits a post's content and keeps the version it replaces as a revision.
class Forum::Post::Update
  include Mandate

  initialize_with :post, :user, :content_markdown

  def call
    # The lock reloads the post, so two edits that arrive together each keep
    # the version they replace.
    changed = post.with_lock do
      raise Forum::PostDeletedError if post.deleted?
      next false if content_markdown == post.content_markdown

      post.revisions.create!(user:, number: post.revisions_count + 1, content_markdown: post.content_markdown)
      post.update!(content_markdown:, edited_at: Time.current, revisions_count: post.revisions_count + 1)
    end

    return post unless changed

    Moderation::Moderate.(post, edited: true)
    post.copy_remote_images_later
    post
  end
end
