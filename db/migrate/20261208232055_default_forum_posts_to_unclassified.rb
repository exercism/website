class DefaultForumPostsToUnclassified < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    # New posts start as 1 (unclassified) until Moderation::Moderate sets their status,
    # as the other moderated tables do. Existing posts keep 0 (skipped).
    change_column_default :forum_posts, :moderation_status, from: 0, to: 1
  end
end
