class AddLastPostNumberToForumThreads < ActiveRecord::Migration[7.1]
  def up
    return if Rails.env.production?

    add_column :forum_threads, :last_post_number, :integer, null: false, default: 0
    execute <<~SQL
      UPDATE forum_threads SET last_post_number = posts.max_number
      FROM (SELECT thread_id, MAX(number) AS max_number FROM forum_posts GROUP BY thread_id) posts
      WHERE posts.thread_id = forum_threads.id
    SQL
  end

  def down
    return if Rails.env.production?

    remove_column :forum_threads, :last_post_number
  end
end
