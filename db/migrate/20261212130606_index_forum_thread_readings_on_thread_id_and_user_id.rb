class IndexForumThreadReadingsOnThreadIdAndUserId < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    # The unread counts join each watched thread to the user's reading of it.
    # Readings are written in thread order, so Postgres can judge the thread_id
    # index cheaper than the (user_id, thread_id) one, and then reads every
    # reader of a busy thread to find one row. With the user in this index,
    # either index finds the one reading.
    add_index :forum_thread_readings, %i[thread_id user_id], name: "index_forum_thread_readings_on_thread_id_and_user_id"
    remove_index :forum_thread_readings, :thread_id, name: "index_forum_thread_readings_on_thread_id"
  end
end
