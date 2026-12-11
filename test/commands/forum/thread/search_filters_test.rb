require "test_helper"

# The filters typed in the search box (see Forum::Thread::ParseSearchQuery),
# each run against Postgres.
class Forum::Thread::SearchFiltersTest < ActiveSupport::TestCase
  setup do
    # Trusted authors' posts aren't held for moderation.
    @alice = create :user, handle: "alice-s", roles: [:staff]
    @bob = create :user, handle: "bob-s", roles: [:staff]
    @parent = Forum::Category.find(:support)
    @sub = Forum::Category.find(:support_content)
    @other = Forum::Category.find(:programming)
    @ruby = create :track, :random_slug
    @python = create :track, :random_slug
    @two_fer = create :practice_exercise, track: @ruby, slug: "two-fer-s"

    @a = thread("Alice on ruby", "Mutex question about locks.", @alice, category: @sub, track: @ruby, exercise: @two_fer)
    @b = thread("Bob on python", "Another mutex question.", @bob, category: @other, track: @python)
    @c = thread("General chat", "Nothing about locks here.", @alice, category: @other)
    Forum::Post::Create.(@b, @alice, "I replied with ![pic](https://example.com/a.png) and a mutex.")
    Forum::Post::Create.(@a, @bob, "Bob replies to the first thread.")
  end

  def found(query, **options) = Forum::Thread::Search.(query, **options).to_a

  test "@handle and user: find threads with posts by that user" do
    assert_equal [@a, @b, @c].to_set, found("@alice-s").to_set
    assert_equal [@a, @b].to_set, found("user:bob-s").to_set
    assert_equal [@b], found("@alice-s mutex replied").to_a
    assert_empty found("@nobody")
  end

  test "the words must be in a post by the user" do
    assert_equal [@b], found("@alice-s with:images")
    assert_empty found("@bob-s locks")
  end

  test "started: finds threads that the user started" do
    assert_equal [@a, @c].to_set, found("started:@alice-s").to_set
    assert_equal [@a], found("started:alice-s mutex")
  end

  test "#category finds a parent's subcategories, #parent:sub only the subcategory" do
    assert_equal [@a], found("#support")
    assert_equal [@a], found("#support:exercises-and-content")
    assert_equal [@a], found("#support:content")
    assert_equal [@b, @c].to_set, found("#programming").to_set
    assert_empty found("#nothing-s")
    assert_equal [@a], found("category:support/exercises-and-content mutex")
  end

  test "locale: finds Translation threads about that language" do
    translation = Forum::Category.find(:support_translation)
    pt_br = Forum::Thread::Create.(@alice, translation, "Glossary", "Mutex terms.", locale: "pt-BR")
    Forum::Thread::Create.(@alice, translation, "Glossário", "Mutex terms.", locale: "de")

    assert_equal [pt_br], found("locale:pt-BR")
    assert_equal [pt_br], found("locale:pt-br mutex")
    assert_equal [pt_br], found("mutex", locale: "pt-BR")
    assert_empty found("locale:pt-BR python")
  end

  test "@word and #word that name no user or category are searched for as words" do
    code = thread("Includes in C", "Why does #include need angle brackets?", @alice, category: @other)
    java = thread("Java annotations", "Should every method have @Override on it?", @bob, category: @other)

    assert_equal [code], found("#include")
    assert_equal [java], found("@Override")
    assert_empty found("user:Override")
  end

  test "a category that the searcher can't see finds nothing" do
    staff = Forum::Category.find(:building_moderators)
    secret = thread("Secret", "Mutex", @alice, category: staff)

    assert_empty found("#building-exercism:moderators")
    assert_empty found("#building-exercism:moderators", user: @bob)
    assert_equal [secret], found("#building-exercism:moderators", user: create(:user, roles: [:moderator]))
  end

  test "track:, track:general and exercise:" do
    assert_equal [@a], found("track:#{@ruby.slug}")
    assert_equal [@a, @b].to_set, found("track:#{@ruby.slug},#{@python.slug}").to_set
    assert_equal [@c], found("track:general")
    assert_equal [@a, @c].to_set, found("track:general,#{@ruby.slug}").to_set
    assert_equal [@a], found("exercise:two-fer-s")
    assert_empty found("track:#{@python.slug} exercise:two-fer-s")
    assert_empty found("track:nope")
  end

  test "status: open, locked, resolved, unresolved and noreplies" do
    @b.update!(locked_at: Time.current)
    @a.update!(resolution_post: @a.posts.find_by(number: 2))

    assert_equal [@a, @c].to_set, found("status:open").to_set
    assert_equal [@b], found("status:locked")
    assert_equal [@a], found("status:resolved")
    assert_equal [@b, @c].to_set, found("status:unresolved").to_set
    assert_equal [@c], found("status:noreplies")
    assert_equal [@c], found("status:open status:unresolved")
    assert_equal [@a], found("status:solved")
    assert_equal [@a], found("status:answered")
    assert_equal [@b, @c].to_set, found("status:unsolved").to_set
  end

  test "in:pinned" do
    @b.update!(pinned_at: Time.current)

    assert_equal [@b], found("in:pinned")
  end

  test "in:title only looks at titles" do
    assert_equal [@a], found("ruby in:title")
    assert_empty found("mutex in:title")
  end

  test "in:first and in:replies look at opening posts and replies" do
    assert_equal [@a, @b].to_set, found("mutex in:first").to_set
    assert_equal [@b], found("mutex in:replies")
    assert_equal [@a], found("in:replies @bob-s")
    assert_equal [@a], found("Alice in:first")
  end

  test "with:images" do
    assert_equal [@b], found("with:images")
    assert_equal [@b], found("mutex with:images")
    assert_empty found("locks with:images")
  end

  test "min_posts, max_posts, min_views and max_views" do
    @c.update!(views_count: 50)
    @a.update!(views_count: 10)

    assert_equal [@a, @b].to_set, found("min_posts:2").to_set
    assert_equal [@c], found("max_posts:1")
    assert_equal [@c], found("min_views:20")
    assert_equal [@a], found("max_views:20 min_posts:1 started:alice-s")
    assert_empty found("min_posts:5")
  end

  test "before: and after: take a year, a month, a day or days ago" do
    stamp = lambda { |thread, time|
      thread.update_columns(created_at: time)
      thread.posts.update_all(created_at: time)
    }
    stamp.(@a, Time.utc(2025, 12, 31, 12))
    stamp.(@b, Time.utc(2026, 3, 9, 12))
    stamp.(@c, Time.utc(2026, 12, 5, 12))

    assert_equal [@b, @c].to_set, found("after:2026").to_set
    assert_equal [@a], found("before:2026")
    assert_empty found("before:2025")
    assert_equal [@b], found("after:2026-03 before:2026-04")
    assert_equal [@b], found("after:2026-03-09 before:2026-03-10")
    assert_empty found("after:2026-03-09 before:2026-03-09")
    travel_to Time.utc(2026, 12, 6, 12) do
      assert_equal [@c], found("after:2")
      assert_equal [@a, @b].to_set, found("before:100").to_set
    end
  end

  test "filters can be used with no words, and with a words query" do
    assert_equal [@a], found("status:open #support")
    assert_equal [@a], found("Alice track:#{@ruby.slug}")
    assert_empty found("python track:#{@ruby.slug}")
  end

  test "order: latest, oldest, likes and views" do
    @a.update_columns(created_at: 3.days.ago, last_posted_at: 1.day.ago, likes_count: 1, views_count: 30)
    @b.update_columns(created_at: 2.days.ago, last_posted_at: 3.days.ago, likes_count: 5, views_count: 10)
    @c.update_columns(created_at: 1.day.ago, last_posted_at: 2.days.ago, likes_count: 0, views_count: 20)

    assert_equal [@a, @c, @b], found("min_posts:0 order:latest")
    assert_equal [@a, @b, @c], found("min_posts:0 order:oldest")
    assert_equal [@b, @a, @c], found("min_posts:0 order:likes")
    assert_equal [@a, @c, @b], found("min_posts:0 order:views")
  end

  test "order:relevance ranks a title match above a post match" do
    assert_equal @a, found("ruby order:relevance").first
    d = thread("Mutex mutex mutex", "Nothing.", @bob, category: @other)
    assert_equal d, found("mutex").first
  end

  test "in:likes finds threads with a post the user liked" do
    Forum::Post::Like.(@b.posts.find_by(number: 2), @bob)

    assert_equal [@b], found("in:likes", user: @bob)
    assert_equal [@b], found("in:likes mutex", user: @bob)
    assert_empty found("in:likes", user: @alice)
    assert_empty found("in:likes")
  end

  test "in:posted finds threads the user posted in, and in:started those they started" do
    assert_equal [@a, @b, @c].to_set, found("in:posted", user: @alice).to_set
    assert_equal [@a, @b].to_set, found("in:posted", user: @bob).to_set
    assert_equal [@a, @c].to_set, found("in:started", user: @alice).to_set
    assert_equal [@b], found("in:started", user: @bob)
  end

  test "in:watching finds threads the user watches" do
    Forum::ThreadWatch.find_or_initialize_by(user: @alice, thread: @c).update!(watching: true)
    Forum::ThreadWatch.find_or_initialize_by(user: @alice, thread: @a).update!(watching: false)

    # Writing in a thread starts a watch, so Alice watches @b as well.
    assert_equal [@b, @c].to_set, found("in:watching", user: @alice).to_set
  end

  test "in:unseen finds threads with unread posts" do
    # Alice has read to the end of the threads she wrote in, and not Bob's reply in @a.
    assert_equal [@a], found("in:unseen", user: @alice)
  end

  test "the personal filters find nothing for a signed-out visitor" do
    %w[in:likes in:posted in:started in:watching in:unseen @me started:me].each do |query|
      assert_empty found(query), query
    end
  end

  test "@me is the person searching" do
    assert_equal [@b], found("@me with:images", user: @alice)
    assert_equal [@a, @c].to_set, found("started:@me", user: @alice).to_set
  end

  test "a filter-only search finds the best post for each thread" do
    matches = Forum::Thread::RetrieveSearchMatches.([@a.id, @b.id], "@bob-s", user: nil)

    assert_equal 2, matches[@a.id].number
    assert_equal @bob, matches[@a.id].user
    assert_equal 1, matches[@b.id].number
    matches = Forum::Thread::RetrieveSearchMatches.([@b.id], "with:images")
    assert_equal 2, matches[@b.id].number
  end

  test "deleted threads and posts and the Moderators category stay out of filter-only searches" do
    Forum::Thread::Delete.(@c)
    staff = Forum::Category.find(:building_moderators)
    thread("Staff chat", "Hello", @alice, category: staff)

    assert_equal [@a, @b].to_set, found("min_posts:0").to_set
    assert_equal 3, found("min_posts:0", user: create(:user, roles: [:moderator])).size
  end

  private
  def thread(title, body, user, category:, track: nil, exercise: nil)
    Forum::Thread::Create.(user, category, title, body, track:, exercise:)
  end
end
