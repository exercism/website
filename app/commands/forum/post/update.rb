class Forum::Post::Update
  include Mandate

  initialize_with :post, :user, :content_markdown

  def call
    return post unless update_content!

    Moderation::Moderate.(post, edited: true)
    Forum::Post::CopyRemoteImages.defer(post)
    LinkTitle::FetchForContent.defer(post)
    Forum::Post::NotifyMentionedUsers.defer(post)
    Forum::Thread::NotifyReaders.(post.thread, lists: false)
    post
  end

  private
  # The lock reloads the post, so two edits that arrive together each keep the version they replace.
  def update_content!
    post.with_lock do
      raise Forum::PostDeletedError if post.deleted?
      next false if content_markdown == post.content_markdown

      post.revisions.create!(user:, number: post.revisions_count + 1, content_markdown: post.content_markdown)
      post.update!(content_markdown:, edited_at: Time.current, revisions_count: post.revisions_count + 1)
    end
  end
end
