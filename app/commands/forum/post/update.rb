# Edits a post's content and keeps the version it replaces as a revision.
class Forum::Post::Update
  include Mandate

  initialize_with :post, :user, :content_markdown

  def call
    raise Forum::PostDeletedError if post.deleted?
    return post if content_markdown == post.content_markdown

    ActiveRecord::Base.transaction do
      post.lock!
      post.revisions.create!(user:, number: post.revisions_count + 1, content_markdown: post.content_markdown)
      post.update!(content_markdown:, edited_at: Time.current, revisions_count: post.revisions_count + 1)
      post
    end
  end
end
