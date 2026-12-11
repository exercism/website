# Tells each person mentioned in the post (User::Notifications::ForumMentionNotification).
# A mention reaches people who don't watch the thread, and it isn't held back
# by an unread notification about the thread, but someone who muted the thread
# hears nothing. After an edit, this runs again, and only people mentioned for
# the first time hear about it, because nobody hears about a post twice.
#
# As in Discourse, only the first MAX_NOTIFIED people mentioned in a version can
# hear about it, and a post notifies at most MAX_NOTIFIED people through mentions
# across all its versions. Later mentions still show as links.
#
# If the author is untrusted, their mentions notify nobody. Their post is held
# until Jev clears it, and clearing it sends no mention notifications, because
# none were made. An edit made after the author has become maturing or trusted
# notifies the people it mentions.
class Forum::Post::NotifyMentionedUsers
  include Mandate

  MAX_NOTIFIED = 10

  queue_as :notifications

  initialize_with :post

  def call
    return if post.user.untrusted?

    # The lock stops two edits that run together from going over the limit.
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
