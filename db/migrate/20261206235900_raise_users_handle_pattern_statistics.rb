# With the default statistics, Postgres estimated 315 users for any handle
# prefix ("ale" matches 19,232), so the community solutions username search
# made one index lookup per matching user. With 1,000 histogram buckets the
# estimate is close, and it picks a hash join that reads the exercise's
# published solutions once. It was set on production by hand, then users
# was analyzed:
#
#   ALTER INDEX index_users_on_lower_handle_pattern ALTER COLUMN 1 SET STATISTICS 1000;
class RaiseUsersHandlePatternStatistics < ActiveRecord::Migration[7.2]
  def up
    return if Rails.env.production?

    execute "ALTER INDEX index_users_on_lower_handle_pattern ALTER COLUMN 1 SET STATISTICS 1000"
  end

  def down
    return if Rails.env.production?

    execute "ALTER INDEX index_users_on_lower_handle_pattern ALTER COLUMN 1 SET STATISTICS -1"
  end
end
