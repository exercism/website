class Forum::Post::HandleModerationStatusChange
  include Mandate

  initialize_with :post

  def call
    return Forum::Post::Delete.(post, actor: post.moderation_actor) if post.moderation_rejected?

    Forum::Thread::UpdateVisibility.(post.thread)
    Forum::Thread::UpdateCounts.(post.thread)
    Forum::Post::QueueDiscourserBadge.(post.user, context: post)
  end
end
