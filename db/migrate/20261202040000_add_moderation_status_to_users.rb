class AddModerationStatusToUsers < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    add_column :users, :moderation_status, :integer, limit: 1, null: false, default: 0
    add_index :users, :moderation_status
  end
end
