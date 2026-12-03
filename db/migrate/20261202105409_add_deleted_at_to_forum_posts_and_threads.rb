class AddDeletedAtToForumPostsAndThreads < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    add_column :forum_posts, :deleted_at, :datetime
    add_column :forum_threads, :deleted_at, :datetime
  end
end
