class Forum::Post::NotifyMentionedUsers
  include Mandate

  MAX_NOTIFIED = 10

  queue_as :notifications

  initialize_with :post

  def call
    return if post.user.untrusted?

    # Lock the post, so two edits that run at the same time can't notify more than MAX_NOTIFIED people between them.
    post.with_lock do
      recipients.first([MAX_NOTIFIED - notified_count, 0].max).each do |user|
        User::Notification::Create.(user, :forum_mention, post:)
      end
    end
  end

  private
  def recipients
    mentioned_ids = Forum::Post::RetrieveMentionedUsers.(post).first(MAX_NOTIFIED).map(&:id)
    Forum::Post::RetrieveNotifiableUsers.(post, mentioned_ids).sort_by { |user| mentioned_ids.index(user.id) }
  end

  def notified_count
    User::Notifications::ForumMentionNotification.
      where(moderated_content_type: Forum::Post.polymorphic_name, moderated_content_id: post.id).count
  end
end
