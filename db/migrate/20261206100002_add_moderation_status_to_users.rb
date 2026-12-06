class AddModerationStatusToUsers < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    add_column :users, :moderation_status, :integer, limit: 1, null: false, default: 0
    # Almost every user is 0 (none), so the index holds only the others, which mentoring filters on.
    add_index :users, :moderation_status, where: "moderation_status <> 0"
  end
end
