# The notifications page shows a user's visible notifications newest first.
# Postgres indexes don't hold the primary key, so with only (user_id) Postgres
# walked the primary key backwards until it found the user's rows. For a user
# whose notifications are all old, that read most of the table. With id in the
# index, Postgres reads the user's newest notifications and stops.
#
# It is created on production by hand, before the old index is dropped:
#
#   CREATE INDEX CONCURRENTLY index_user_notifications_on_user_id_and_id
#     ON user_notifications (user_id, id);
#   DROP INDEX CONCURRENTLY index_user_notifications_on_user_id;
class ReplaceUserNotificationsUserIdIndex < ActiveRecord::Migration[7.2]
  disable_ddl_transaction!

  def up
    return if Rails.env.production?

    add_index :user_notifications, %i[user_id id], name: "index_user_notifications_on_user_id_and_id",
      algorithm: :concurrently, if_not_exists: true
    remove_index :user_notifications, name: "index_user_notifications_on_user_id", algorithm: :concurrently, if_exists: true
  end

  def down
    return if Rails.env.production?

    add_index :user_notifications, :user_id, name: "index_user_notifications_on_user_id",
      algorithm: :concurrently, if_not_exists: true
    remove_index :user_notifications, name: "index_user_notifications_on_user_id_and_id", algorithm: :concurrently, if_exists: true
  end
end
