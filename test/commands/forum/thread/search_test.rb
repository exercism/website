require "test_helper"

# InnoDB adds rows to a FULLTEXT index only when their transaction commits,
# so these tests run outside the usual test transaction and clean up after
# themselves.
class Forum::Thread::SearchTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    # Deleted rows stay in a FULLTEXT index until the table is rebuilt, and
    # they still change the relevance scores. Rebuilding gives every test the
    # same scores, whichever tests ran before it.
    %w[forum_threads forum_posts].each { |table| ActiveRecord::Base.connection.execute("OPTIMIZE TABLE #{table}") }

    @user = create :user
    @ruby = create :forum_category, slug: "ruby-#{SecureRandom.hex(3)}"
    @staff = create :forum_category, :staff_only

    @title_match = create_thread("Borrow checker trouble", "The borrow checker stops my code compiling.")
    @post_match = create_thread("Help with lifetimes", "The borrow checker rejects my function.")
    @resolved = create_thread("Concurrency in bank accounts", "Add a lock around the balance.")
    @resolved.update!(resolution_post: create(:forum_post, thread: @resolved, user: @user, content_markdown: "Use a mutex lock."))
    create_thread("Borrow checker for staff", "Secret plans", category: @staff)
    create_thread("Something unrelated", "Nothing to see here.")
  end

  teardown do
    Forum::Thread.update_all(resolution_post_id: nil)
    [Forum::ThreadReading, Forum::Like, Forum::PostRevision, Forum::ThreadWatch, Forum::Post, Forum::Thread].each(&:delete_all)
    Forum::Category.where.not(parent_id: nil).delete_all
    Forum::Category.delete_all
    @user.avatar.purge
    @user.destroy!
  end

  test "matches titles and posts, and ranks a match in both above a post-only match" do
    results = Forum::Thread::Search.("borrow checker")

    assert_equal [@title_match, @post_match], results.to_a
  end

  test "leaves out staff-only categories for signed-out visitors and normal users" do
    refute_includes Forum::Thread::Search.("secret plans").to_a.map(&:title), "Borrow checker for staff"
    refute_includes Forum::Thread::Search.("secret plans", user: @user).to_a.map(&:title), "Borrow checker for staff"
  end

  test "searches staff-only categories for moderators" do
    moderator = create :user, roles: [:moderator]

    assert_includes Forum::Thread::Search.("secret plans", user: moderator).to_a.map(&:title), "Borrow checker for staff"
    assert_equal ["Borrow checker for staff"],
      Forum::Thread::Search.("secret plans", category: @staff, user: moderator).to_a.map(&:title)
  ensure
    moderator&.avatar&.purge
    moderator&.destroy!
  end

  test "leaves out deleted threads for moderators too" do
    moderator = create :user, roles: [:moderator]
    Forum::Thread::Delete.(@title_match)

    refute_includes Forum::Thread::Search.("borrow checker", user: moderator).to_a, @title_match
  ensure
    moderator&.avatar&.purge
    moderator&.destroy!
  end

  test "leaves out deleted threads and posts" do
    Forum::Thread::Delete.(@title_match)
    Forum::Post::Delete.(@resolved.posts.find_by(number: 2))

    assert_equal [@post_match], Forum::Thread::Search.("borrow checker").to_a
    assert_empty Forum::Thread::Search.("mutex").to_a
  end

  test "filters by category, track and resolved" do
    track = create :track, :random_slug
    @resolved.update!(track:)

    assert_equal [@resolved], Forum::Thread::Search.("lock", category: @ruby).to_a
    assert_empty Forum::Thread::Search.("lock", category: create(:forum_category)).to_a
    assert_equal [@resolved], Forum::Thread::Search.("lock", track:).to_a
    assert_equal [@resolved], Forum::Thread::Search.("lock", resolved: true).to_a
    assert_empty Forum::Thread::Search.("lock", resolved: false).to_a
  end

  test "finds nothing for words MySQL ignores" do
    assert_empty Forum::Thread::Search.("the").to_a
    assert_empty Forum::Thread::Search.("in").to_a
    assert_empty Forum::Thread::Search.("  ").to_a
  end

  test "picks the best matching post for each result" do
    matches = Forum::Thread::RetrieveSearchMatches.([@resolved.id, @title_match.id], "mutex")

    assert_equal 2, matches[@resolved.id].number
    assert_equal 1, matches[@title_match.id].number
  end

  test "limits matches to the days between after and before, both included" do
    # @title_match and @post_match are today. Move them and their posts.
    day = lambda { |thread, date|
      thread.update_columns(created_at: date.noon)
      thread.posts.update_all(created_at: date.noon)
    }
    day.(@title_match, Date.new(2026, 12, 1))
    day.(@post_match, Date.new(2026, 12, 3))

    both = [@title_match, @post_match]
    assert_equal both.to_set, Forum::Thread::Search.("borrow checker").to_set
    assert_equal [@post_match], Forum::Thread::Search.("borrow checker", after: Date.new(2026, 12, 2)).to_a
    assert_equal [@post_match], Forum::Thread::Search.("borrow checker", after: Date.new(2026, 12, 3)).to_a
    assert_equal [@title_match], Forum::Thread::Search.("borrow checker", before: Date.new(2026, 12, 2)).to_a
    assert_equal [@title_match], Forum::Thread::Search.("borrow checker", before: Date.new(2026, 12, 1)).to_a
    assert_equal [@post_match],
      Forum::Thread::Search.("borrow checker", after: Date.new(2026, 12, 3), before: Date.new(2026, 12, 3)).to_a
    assert_empty Forum::Thread::Search.("borrow checker", after: Date.new(2026, 12, 4)).to_a
  end

  test "a thread still matches on a later post in the period, and its best post comes from the period" do
    [@title_match, @post_match].each do |thread|
      thread.update_columns(created_at: Time.utc(2026, 12, 1, 12))
      thread.posts.update_all(created_at: Time.utc(2026, 12, 1, 12))
    end
    reply = Forum::Post::Create.(@post_match, @user, "Another borrow checker question")
    reply.update_columns(created_at: Time.utc(2026, 12, 4, 12))

    assert_equal [@post_match], Forum::Thread::Search.("borrow checker", after: Date.new(2026, 12, 4)).to_a
    matches = Forum::Thread::RetrieveSearchMatches.([@post_match.id], "borrow checker", after: Date.new(2026, 12, 4))
    assert_equal reply, matches[@post_match.id]
  end

  private
  def create_thread(title, body, category: @ruby)
    Forum::Thread::Create.(@user, category, title, body)
  end
end
