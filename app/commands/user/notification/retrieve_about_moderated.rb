# The notifications about a piece of content, or about everything a user wrote.
class User::Notification::RetrieveAboutModerated
  include Mandate

  initialize_with :subject

  def call
    case subject
    when User
      about_everything_written_by_user
    else
      about(subject.class, subject.id)
    end
  end

  private
  def about_everything_written_by_user
    Moderation.content_classes.map { |klass| about(klass, written_by_user(klass)) }.reduce(:or)
  end

  def about(klass, ids) = User::Notification.where(moderated_content_type: klass.polymorphic_name, moderated_content_id: ids)
  def written_by_user(klass) = klass.where(klass.moderation_author_column => subject.id).select(:id)
end
