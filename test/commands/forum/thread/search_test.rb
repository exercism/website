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
    [Forum::ThreadReading, Forum::Like, Forum::PostRevision, Forum::ThreadTag, Forum::Post, Forum::Thread, Forum::Tag].each(&:delete_all)
    Forum::Category.where.not(parent_id: nil).delete_all
    Forum::Category.delete_all
    @user.avatar.purge
    @user.destroy!
  end

  test "matches titles and posts, and ranks a match in both above a post-only match" do
    results = Forum::Thread::Search.("borrow checker")

    assert_equal [@title_match, @post_match], results.to_a
  end

  test "leaves out staff-only categories" do
    refute_includes Forum::Thread::Search.("secret plans").to_a.map(&:title), "Borrow checker for staff"
  end

  test "leaves out deleted threads and posts" do
    Forum::Thread::Delete.(@title_match)
    Forum::Post::Delete.(@resolved.posts.find_by(number: 2))

    assert_equal [@post_match], Forum::Thread::Search.("borrow checker").to_a
    assert_empty Forum::Thread::Search.("mutex").to_a
  end

  test "filters by category, tag and resolved" do
    tag = create :forum_tag, name: "concurrency-#{SecureRandom.hex(3)}"
    @resolved.thread_tags.create!(tag:)

    assert_equal [@resolved], Forum::Thread::Search.("lock", category: @ruby).to_a
    assert_empty Forum::Thread::Search.("lock", category: create(:forum_category)).to_a
    assert_equal [@resolved], Forum::Thread::Search.("lock", tag:).to_a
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

  private
  def create_thread(title, body, category: @ruby)
    Forum::Thread::Create.(@user, category, title, body)
  end
end
