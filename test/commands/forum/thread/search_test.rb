require "test_helper"

class Forum::Thread::SearchTest < ActiveSupport::TestCase
  setup do
    # Trusted authors' posts aren't held for moderation.
    @user = create :user, roles: [:staff]
    @ruby = Forum::Category.find(:programming)
    @staff = Forum::Category.find(:building_moderators)

    @title_match = create_thread("Borrow checker trouble", "The borrow checker stops my code compiling.")
    @post_match = create_thread("Help with lifetimes", "The borrow checker rejects my function.")
    @resolved = create_thread("Concurrency in bank accounts", "Add a lock around the balance.")
    @resolved.update!(resolution_post: create(:forum_post, thread: @resolved, user: @user, content_markdown: "Use a mutex lock."))
    create_thread("Borrow checker for staff", "Secret plans", category: @staff)
    create_thread("Something unrelated", "Nothing to see here.")
  end

  test "matches titles and posts, and ranks a match in both above a post-only match" do
    results = Forum::Thread::Search.("borrow checker")

    assert_equal [@title_match, @post_match], results.to_a
  end

  test "leaves out the Moderators category for signed-out visitors and normal users" do
    refute_includes Forum::Thread::Search.("secret plans").to_a.map(&:title), "Borrow checker for staff"
    refute_includes Forum::Thread::Search.("secret plans", user: @user).to_a.map(&:title), "Borrow checker for staff"
  end

  test "searches the Moderators category for moderators" do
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

  test "leaves out a disabled author's replies for moderators too" do
    @resolved.posts.find_by(number: 2).update_column(:moderation_status, :author_disabled)

    assert_empty Forum::Thread::Search.("mutex").to_a
    assert_empty Forum::Thread::Search.("mutex", user: create(:user, roles: [:moderator])).to_a
  end

  test "leaves out a disabled author's thread that nobody else replied to for moderators too" do
    moderator = create :user, roles: [:moderator]
    @title_match.first_post.update_column(:moderation_status, :author_disabled)
    Forum::Thread::UpdateVisibility.(@title_match)

    refute_includes Forum::Thread::Search.("borrow checker", user: moderator).to_a, @title_match
  ensure
    moderator&.avatar&.purge
    moderator&.destroy!
  end

  test "leaves out posts others can't read, apart from the searcher's own and for moderators" do
    reply = @resolved.posts.find_by(number: 2)

    %i[flagged unchecked_presume_unsafe unclassified].each do |status|
      reply.update_column(:moderation_status, status)

      assert_empty Forum::Thread::Search.("mutex").to_a
      assert_empty Forum::Thread::Search.("mutex", user: create(:user)).to_a
      assert_equal [@resolved], Forum::Thread::Search.("mutex", user: @user).to_a
      assert_equal [@resolved], Forum::Thread::Search.("mutex", user: create(:user, roles: [:moderator])).to_a
    end
  end

  test "leaves out the posts of authors in purgatory" do
    author = create :user, moderation_status: :purgatory
    create :forum_post, thread: @post_match, user: author, content_markdown: "Try a mutex"

    assert_equal [@resolved], Forum::Thread::Search.("mutex").to_a
  end

  test "leaves out threads with a flagged opening post" do
    @title_match.first_post.update_column(:moderation_status, :flagged)
    Forum::Thread::UpdateVisibility.(@title_match)

    assert_equal [@post_match], Forum::Thread::Search.("borrow checker").to_a
  end

  test "filters by category, track and resolved" do
    track = create :track, :random_slug
    @resolved.update!(track:)

    assert_equal [@resolved], Forum::Thread::Search.("lock", category: @ruby).to_a
    assert_empty Forum::Thread::Search.("lock", category: Forum::Category.find(:off_topic)).to_a
    assert_equal [@resolved], Forum::Thread::Search.("lock", track:).to_a
  end

  test "finds nothing for words that Postgres ignores" do
    assert_empty Forum::Thread::Search.("the").to_a
    assert_empty Forum::Thread::Search.("how to").to_a
    assert_empty Forum::Thread::Search.("  ").to_a
  end

  test "finds the short names of languages" do
    go = create_thread("Go slices", "Appending to a slice in Go.")
    c = create_thread("C pointers", "What does the C star mean?")
    r = create_thread("R data frames", "Filtering rows in R.")

    assert_equal [go], Forum::Thread::Search.("go").to_a
    assert_equal [c], Forum::Thread::Search.("c").to_a
    assert_equal [r], Forum::Thread::Search.("r").to_a
  end

  test "matches other forms of a word" do
    assert_equal [@resolved], Forum::Thread::Search.("locks").to_a
    assert_equal [@title_match], Forum::Thread::Search.("compile").to_a
  end

  test "reads quotes, or and a minus sign in the query" do
    assert_equal_arrays [@title_match, @post_match], Forum::Thread::Search.("borrow checker")
    assert_equal [@title_match], Forum::Thread::Search.("borrow checker -rejects").to_a
    assert_equal_arrays [@resolved, @post_match], Forum::Thread::Search.("mutex OR rejects")
    assert_equal [@title_match], Forum::Thread::Search.('"borrow checker stops"').to_a
    assert_empty Forum::Thread::Search.('"checker borrow"').to_a
  end

  test "matches the start of the last word in titles and posts" do
    loops = create_thread("Programming with loops", "Nothing here.")

    assert_equal [loops], Forum::Thread::Search.("programmin").to_a
    assert_equal [loops], Forum::Thread::Search.("with programmin").to_a
    assert_equal [@post_match], Forum::Thread::Search.("borrow functio").to_a
    assert_equal [@post_match], Forum::Thread::Search.("functio order:latest").to_a
    assert_empty Forum::Thread::Search.("mutex functio").to_a
    assert_empty Forum::Thread::Search.("functio borrow").to_a
  end

  test "lists threads with the whole word before those with a longer one" do
    whole = create_thread("Weekend plans", "Let's have some fun.")
    title = create_thread("Functional languages", "Which do you like?")
    title.update!(last_posted_at: 1.day.ago)
    whole.update!(last_posted_at: 2.days.ago)

    assert_equal [whole, title, @post_match], Forum::Thread::Search.("fun").to_a
  end

  test "keeps the newest threads with the whole word when many have a longer one" do
    whole = create_thread("Weekend plans", "Let's have some fun.")
    filler = create_thread("Practice", "Nothing here.")
    insert_posts(filler, Forum::Thread::Search::MAX_SCORED_MATCHES, "A function")

    assert_equal [whole, filler], Forum::Thread::Search.("fun").to_a
  end

  test "matches the start of a word from three letters" do
    assert_equal [@post_match], Forum::Thread::Search.("fun").to_a
    assert_empty Forum::Thread::Search.("fu").to_a
  end

  test "matches a last word in quotes or left out only as typed" do
    assert_empty Forum::Thread::Search.('"functio"').to_a
    assert_empty Forum::Thread::Search.('"my functio').to_a
    assert_equal_arrays [@title_match, @post_match], Forum::Thread::Search.("borrow checker -functio")
    assert_equal_arrays [@title_match, @post_match], Forum::Thread::Search.("borrow checker - functio")
    assert_equal [@title_match], Forum::Thread::Search.("borrow checker -function").to_a
  end

  test "matches the start of the last word after quotes, or and a minus sign" do
    assert_equal [@post_match], Forum::Thread::Search.('"borrow checker" functio').to_a
    assert_equal_arrays [@resolved, @post_match], Forum::Thread::Search.("mutex or functio")
    assert_empty Forum::Thread::Search.("-rejects functio").to_a
  end

  test "matches the start of a word with punctuation in it" do
    thread = create_thread("Sean O'Brien uses Enum.map", "It's a two-fer.")

    ["o'brie", "enum.ma", "two-fe", "enum,"].each do |query|
      assert_equal [thread], Forum::Thread::Search.(query).to_a, query
    end
    ["fun'ctio", "fun\\ctio", "fun:*", "fun&ctio", "fun|x", "fun!(", "'fun", "fun' | 'x", "fun\\"].each do |query|
      Forum::Thread::Search.(query).to_a
    end
  end

  test "picks the post with the whole word, then the latest with a longer one" do
    partial = create :forum_post, thread: @resolved, user: @user, content_markdown: "It is functional."
    latest = create :forum_post, thread: @resolved, user: @user, content_markdown: "Write a function."
    assert_equal latest, Forum::Thread::RetrieveSearchMatches.([@resolved.id], "functio")[@resolved.id]

    partial.update!(content_markdown: "This is fun.")
    assert_equal partial, Forum::Thread::RetrieveSearchMatches.([@resolved.id], "fun")[@resolved.id]
  end

  test "does not read the query as SQL" do
    assert_empty Forum::Thread::Search.("'; DROP TABLE forum_posts; --").to_a
    assert_empty Forum::Thread::Search.("a & b | !(").to_a
  end

  test "picks the best matching post for each result" do
    matches = Forum::Thread::RetrieveSearchMatches.([@resolved.id, @title_match.id], "mutex")

    assert_equal 2, matches[@resolved.id].number
    assert_equal 1, matches[@title_match.id].number
  end

  test "limits matches to the days from the start of after to the start of before" do
    # @title_match and @post_match are today. Move them and their posts.
    day = lambda { |thread, date|
      thread.update_columns(created_at: date.noon)
      thread.posts.update_all(created_at: date.noon)
    }
    day.(@title_match, Date.new(2026, 12, 1))
    day.(@post_match, Date.new(2026, 12, 3))

    both = [@title_match, @post_match]
    assert_equal_arrays both, Forum::Thread::Search.("borrow checker")
    assert_equal [@post_match], Forum::Thread::Search.("borrow checker", after: Date.new(2026, 12, 2)).to_a
    assert_equal [@post_match], Forum::Thread::Search.("borrow checker", after: Date.new(2026, 12, 3)).to_a
    assert_equal [@title_match], Forum::Thread::Search.("borrow checker", before: Date.new(2026, 12, 2)).to_a
    assert_empty Forum::Thread::Search.("borrow checker", before: Date.new(2026, 12, 1)).to_a
    assert_equal [@post_match],
      Forum::Thread::Search.("borrow checker", after: Date.new(2026, 12, 3), before: Date.new(2026, 12, 4)).to_a
    assert_empty Forum::Thread::Search.("borrow checker", after: Date.new(2026, 12, 3), before: Date.new(2026, 12, 3)).to_a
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

  test "relevance scores only the newest matching posts, and the other orders list every match" do
    old = create_thread("Stack overflow", "Recursion, recursion and more recursion.")
    filler = create_thread("Practice", "Nothing here.")
    strong = create_thread("Recursion depth", "Recursion again, recursion everywhere.")
    weak = create_thread("Tail calls", "This uses recursion.")
    # With the opening posts of strong and weak, these are the newest
    # matches, which leaves out the old thread's post.
    insert_posts(filler, Forum::Thread::Search::MAX_SCORED_MATCHES - 2, "Recursion")

    results = Forum::Thread::Search.("recursion")
    assert_equal [filler, strong, weak], results.to_a
    assert_equal 3, results.total_count

    latest = Forum::Thread::Search.("recursion order:latest")
    assert_equal_arrays [filler, strong, weak, old], latest
    assert_equal 4, latest.total_count
  end

  test "relevance scores the newest matches in the threads that meet the filters" do
    track = create :track, :random_slug
    in_track = create_thread("Track question", "Recursion in this track.")
    in_track.update!(track:)
    other = create_thread("Other question", "Nothing here.")
    insert_posts(other, Forum::Thread::Search::MAX_SCORED_MATCHES, "Recursion")

    assert_equal [other], Forum::Thread::Search.("recursion").to_a
    assert_equal [in_track], Forum::Thread::Search.("recursion", track:).to_a
  end

  private
  def create_thread(title, body, category: @ruby)
    Forum::Thread::Create.(@user, category, title, body)
  end

  # Adds `count` replies to `thread`, faster than creating each one.
  def insert_posts(thread, count, content)
    Forum::Post.insert_all(Array.new(count) do |i|
      {
        thread_id: thread.id, user_id: @user.id, number: i + 2, content_markdown: content, content_html: "<p>#{content}</p>",
        moderation_status: Forum::Post.moderation_statuses[:skipped], created_at: Time.current, updated_at: Time.current
      }
    end)
  end

  test "searches the bootcamp category for bootcamp members only" do
    bootcamp = Forum::Category.find(:bootcamp)
    create_thread("Bootcamp project help", "My snake game is stuck", category: bootcamp)
    attendee = create :user
    attendee.data.update!(bootcamp_attendee: true)

    assert_equal ["Bootcamp project help"], Forum::Thread::Search.("snake game", user: attendee).to_a.map(&:title)
    assert_empty Forum::Thread::Search.("snake game", user: @user).to_a
    assert_empty Forum::Thread::Search.("snake game").to_a
  end
end
