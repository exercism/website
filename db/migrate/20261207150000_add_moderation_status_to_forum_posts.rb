class AddModerationStatusToForumPosts < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    # Every post starts as 0 (skipped). The forum doesn't call Moderation::Moderate
    # yet, so new posts keep this default until it does.
    add_column :forum_posts, :moderation_status, :integer, limit: 1, null: false, default: 0
  end
end
