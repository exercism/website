class Moderation::RetrieveNotificationsAboutContent
  include Mandate

  initialize_with :content

  def call
    User::Notification.where(moderated_content_type: content.class.polymorphic_name, moderated_content_id: content.id)
  end
end
