class AddWatchersCountToForumThreads < ActiveRecord::Migration[7.2]
  def up
    return if Rails.env.production?

    add_column :forum_threads, :watchers_count, :integer, default: 0, null: false
    execute <<~SQL
      UPDATE forum_threads
      SET watchers_count = (
        SELECT COUNT(*) FROM forum_thread_watches
        WHERE forum_thread_watches.thread_id = forum_threads.id AND forum_thread_watches.watching
      )
    SQL
  end

  def down
    return if Rails.env.production?

    remove_column :forum_threads, :watchers_count
  end
end
