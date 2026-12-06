class RemoveOldModerationColumnsFromUsers < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    remove_column :users, :disabled_at, :datetime
    remove_column :users, :shadow_banned_at, :datetime
    remove_column :users, :shadow_banned_by_id, :bigint
  end
end
