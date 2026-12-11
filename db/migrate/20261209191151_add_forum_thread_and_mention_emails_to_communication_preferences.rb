class AddForumThreadAndMentionEmailsToCommunicationPreferences < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    add_column :user_communication_preferences, :email_on_forum_thread_notification, :boolean, default: true, null: false
    add_column :user_communication_preferences, :email_on_forum_mention_notification, :boolean, default: true, null: false
  end
end
