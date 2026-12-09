# The notifications about everything a user wrote, of every kind of moderated content.
class Moderation::RetrieveNotificationsAboutUser
  include Mandate

  initialize_with :user

  def call = Moderation.content_classes.map { |klass| about(klass) }.reduce(:or)

  private
  def about(klass)
    User::Notification.where(moderated_content_type: klass.polymorphic_name, moderated_content_id: written_by_user(klass))
  end

  def written_by_user(klass) = klass.where(klass.moderation_author_column => user.id).select(:id)
end
