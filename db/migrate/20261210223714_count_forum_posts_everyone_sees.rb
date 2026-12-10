class CountForumPostsEveryoneSees < ActiveRecord::Migration[7.2]
  def up
    return if Rails.env.production?

    # posts_count was a counter cache of every post. It is now the number of
    # posts everyone sees (see Forum::Thread::UpdateCounts).
    execute <<~SQL.squish
      UPDATE forum_threads SET posts_count = (
        SELECT COUNT(*) FROM forum_posts
        WHERE forum_posts.thread_id = forum_threads.id AND (#{Forum::Post.listed_for_sql(nil)})
      )
    SQL
  end

  def down; end
end
