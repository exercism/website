# This index serves ApplicationRecord.where_starts_with(:handle, ...), which the
# username search uses. It includes id and handle, so the search can use an index-only
# scan. It is created on production by hand, with the same name and definition:
#
#   CREATE INDEX CONCURRENTLY index_users_on_lower_handle_pattern
#     ON users (lower(handle::text) text_pattern_ops) INCLUDE (id, handle);
class AddUsersLowerHandlePatternIndex < ActiveRecord::Migration[7.2]
  disable_ddl_transaction!

  def up
    return if Rails.env.production?

    # Rails ignores `opclass:` for an expression, so the operator class is part
    # of the expression string.
    add_index :users, "lower(handle::text) text_pattern_ops",
      name: "index_users_on_lower_handle_pattern",
      include: %i[id handle],
      algorithm: :concurrently, if_not_exists: true
  end

  def down
    return if Rails.env.production?

    remove_index :users, name: "index_users_on_lower_handle_pattern",
      algorithm: :concurrently, if_exists: true
  end
end
