# Sends the notifications held back while content was being checked or flagged,
# or while its author was in purgatory. The subject is a piece of content,
# or a user whose content has just been cleared.
# Only Moderation::UpdateContentStatus and Moderation::UpdateUserStatus call this.
class Moderation::ReleaseNotifications
  include Mandate

  initialize_with :subject

  def call
    User::Notification.pending.about_moderated(subject).find_each do |notification|
      User::Notification::Activate.(notification)
    end
  end
end
