require "test_helper"

class ApplicationRecordTest < ActiveSupport::TestCase
  test "where_starts_with" do
    handles = %w[ihz ihzz ihzed iia ii ih-a ih9 ih99 ih0 ih Ihx zzz z9 a-b a-c a--d ab abc]
    handles.each { |handle| create :user, handle: }

    starting = ->(term) { User.where_starts_with(:handle, term).pluck(:handle) }

    assert_equal_arrays %w[ihz ihzed ihzz], starting.("ihz")
    assert_equal_arrays %w[ihz ihzed ihzz], starting.("IHZ")
    assert_equal_arrays %w[ih9 ih99], starting.("ih9")
    assert_equal_arrays %w[a--d a-b a-c], starting.("a-")
    assert_equal_arrays %w[ih-a], starting.("ih-")
    assert_equal_arrays %w[ih0], starting.("ih0")
    assert_equal_arrays %w[Ihx], starting.("ihx")
    assert_equal_arrays %w[z9 zzz], starting.("z")
    assert_equal_arrays %w[zzz], starting.("zz")
    assert_equal_arrays %w[ab abc], starting.("ab")
    assert_equal_arrays %w[Ihx], starting.("iHX")
    assert_empty starting.("")
    assert_empty starting.(nil)
    assert_empty starting.("ihq")
    assert_empty starting.("a%")
    assert_empty starting.("i_z")
  end

  test "where_starts_with uses the lower handle pattern index" do
    create :user, handle: "ihzed"

    plan = User.transaction do
      # A table this small would otherwise get a sequential scan.
      User.connection.execute("SET LOCAL enable_seqscan = off")
      User.connection.select_values("EXPLAIN #{User.where_starts_with(:handle, 'ihz').to_sql}").join("\n")
    end

    assert_includes plan, "index_users_on_lower_handle_pattern"
  end

  test "a column added while the app runs does not break cached queries" do
    user = create :user

    # Prepares and caches the statement for this lookup on this connection.
    User.find(user.id)

    # Production schema changes are applied by hand while the app runs, so
    # the app still has the old column list when the column appears.
    User.connection.execute("ALTER TABLE users ADD COLUMN added_while_running integer")

    # The test runs inside a transaction, where Rails can't retry a stale
    # cached statement and would raise PreparedStatementCacheExpired.
    assert_equal user, User.find(user.id)
  end
end
