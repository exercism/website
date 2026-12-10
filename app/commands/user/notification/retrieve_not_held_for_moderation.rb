# The notifications that moderation is not holding back. A notification is held while it is
# pending and its content holds notifications. An unread notification about content that
# became held is still in the recipient's list, so it can always be marked as read.
# For each kind of content, every pending notification looks its content up by primary key,
# so this stays cheap for a user with many notifications.
class User::Notification::RetrieveNotHeldForModeration
  include Mandate

  initialize_with :notifications

  def call
    Moderation.content_classes.inject(notifications) do |remaining, klass|
      remaining.where.not(held_about(klass))
    end
  end

  private
  def held_about(klass)
    table[:status].eq(User::Notification.statuses[:pending]).
      and(table[:moderated_content_type].eq(klass.polymorphic_name)).
      and(holding_content(klass).arel.exists)
  end

  def holding_content(klass) = klass.holding_notifications.where(klass.arel_table[:id].eq(table[:moderated_content_id]))
  def table = User::Notification.arel_table
end
