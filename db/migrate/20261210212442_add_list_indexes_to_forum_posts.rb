class AddListIndexesToForumPosts < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    # Unread counts look for a post after the last one a reader has read, in
    # each thread they have read. A reader can have read thousands of threads,
    # and this lets each look end in the index without reading the posts.
    add_index :forum_posts, %i[thread_id number], where: "deleted_at IS NULL",
      name: "index_forum_posts_on_thread_id_and_number_live"

    # Lists find the few threads that moderation can hide by their opening
    # posts' statuses (see Forum::Thread.moderated_threads_sql).
    add_index :forum_posts, %i[moderation_status thread_id], where: "number = 1",
      name: "index_forum_posts_opening_on_moderation_status"
  end
end
