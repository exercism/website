class AddModeratedContentToUserNotifications < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    change_table :user_notifications, bulk: true do |t|
      t.string :moderated_content_type, null: true
      t.bigint :moderated_content_id, null: true
    end
    add_index :user_notifications, %i[moderated_content_type moderated_content_id], name: "idx_user_notifications_on_moderated_content"
  end
end
