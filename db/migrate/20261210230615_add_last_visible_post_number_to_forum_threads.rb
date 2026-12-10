class AddLastVisiblePostNumberToForumThreads < ActiveRecord::Migration[7.2]
  def up
    return if Rails.env.production?

    # The number of the last post everyone sees, so unread counts compare each
    # reading with it, and don't look through the thread's posts (see
    # Forum::Thread::UpdateCounts).
    add_column :forum_threads, :last_visible_post_number, :integer, null: false, default: 0

    execute <<~SQL.squish
      UPDATE forum_threads SET last_visible_post_number = COALESCE((
        SELECT MAX(forum_posts.number) FROM forum_posts
        WHERE forum_posts.thread_id = forum_threads.id AND (#{Forum::Post.listed_for_sql(nil)})
      ), 0)
    SQL
  end

  def down
    return if Rails.env.production?

    remove_column :forum_threads, :last_visible_post_number
  end
end
