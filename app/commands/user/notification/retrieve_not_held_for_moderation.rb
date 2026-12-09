# The notifications that User::Notification#held_for_moderation? would not hold.
# For each kind of content, every notification looks its content up by primary key,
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
    table[:moderated_content_type].eq(klass.polymorphic_name).and(holding_content(klass).arel.exists)
  end

  def holding_content(klass) = klass.holding_notifications.where(klass.arel_table[:id].eq(table[:moderated_content_id]))
  def table = User::Notification.arel_table
end
