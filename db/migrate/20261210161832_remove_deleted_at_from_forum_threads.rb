class RemoveDeletedAtFromForumThreads < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    remove_column :forum_threads, :deleted_at, :datetime
  end
end
