class AddEmailOnForumPostNotificationToCommunicationPreferences < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    add_column :user_communication_preferences, :email_on_forum_post_notification, :boolean, default: true, null: false
  end
end
