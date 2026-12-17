require "test_helper"

class Forum::FeedsControllerTest < ActionDispatch::IntegrationTest
  test "the forum's feed lists the newest threads with their opening posts" do
    author = create :user, handle: "alice"
    older = create :forum_thread, title: "Older thread"
    create :forum_post, thread: older
    thread = create :forum_thread, title: "Loops in Ruby", user: author
    post = create :forum_post, thread:, user: author, content_markdown: "How do **loops** work?"

    get forum_feed_path

    assert_response :ok
    assert_equal "application/rss+xml", response.media_type
    assert_equal(["Loops in Ruby", "Older thread"], items.map { |item| item.at("title").text })

    item = items.first
    url = forum_thread_url(thread.slug, thread)
    assert_equal url, item.at("link").text
    assert_equal url, item.at("guid").text
    assert_equal "true", item.at("guid")["isPermaLink"]
    assert_equal "alice", item.at("dc|creator", "dc" => "http://purl.org/dc/elements/1.1/").text
    assert_equal post.created_at.rfc822, item.at("pubDate").text
    assert_includes item.at("description").text, "<strong>loops</strong>"
    assert_equal "All threads | Exercism", feed.at("channel > title").text
    assert_equal forum_root_url, feed.at("channel > link").text
  end

  test "a list's feed takes the list's path and filters" do
    ruby = create :track, slug: "ruby", title: "Ruby"
    unresolved = create :forum_thread, track: ruby, title: "Unresolved"
    create :forum_post, thread: unresolved
    resolved = create :forum_thread, track: ruby, title: "Resolved"
    answer = create :forum_post, thread: resolved
    resolved.update!(resolution_post: answer)
    other = create :forum_thread, title: "Off topic"
    create :forum_post, thread: other

    get forum_list_feed_path("programming", "ruby", status: "unresolved")

    assert_response :ok
    assert_equal(["Unresolved"], items.map { |item| item.at("title").text })
    assert_equal "Programming - Ruby | Exercism", feed.at("channel > title").text
  end

  test "a list that doesn't exist is a 404" do
    get forum_list_feed_path("programming", "nope")

    assert_response :not_found
  end

  test "a thread's feed lists its newest posts" do
    thread = create :forum_thread, title: "Loops in Ruby"
    create :forum_post, thread:, content_markdown: "The question"
    reply = create :forum_post, thread:, content_markdown: "The answer"

    get forum_thread_feed_path(thread.slug, thread)

    assert_response :ok
    assert_equal(["The answer", "The question"], items.map { |item| Nokogiri::HTML(item.at("description").text).text.strip })
    url = forum_thread_post_url(thread.slug, thread, reply.number)
    assert_equal url, items.first.at("link").text
    assert_equal url, items.first.at("guid").text
    assert_equal "Loops in Ruby", items.first.at("title").text
    assert_equal forum_thread_url(thread.slug, thread), feed.at("channel > link").text
  end

  test "the posts feed lists the newest posts across the forum" do
    first = create :forum_post, content_markdown: "First"
    second = create :forum_post, content_markdown: "Second"

    get forum_posts_feed_path

    assert_response :ok
    assert_equal(
      [forum_thread_post_url(second.thread.slug, second.thread, 1), forum_thread_post_url(first.thread.slug, first.thread, 1)],
      items.map { |item| item.at("guid").text }
    )
  end

  test "a signed-out feed leaves out what only some people can see" do
    bootcamp = create :forum_thread, category: Forum::Category.find(:bootcamp)
    create :forum_post, thread: bootcamp
    thread = create :forum_thread
    create :forum_post, thread:, content_markdown: "Visible"
    create :forum_post, thread:, content_markdown: "Being checked", moderation_status: :flagged

    get forum_feed_path
    assert_equal([thread.title], items.map { |item| item.at("title").text })

    get forum_posts_feed_path
    assert_equal(["Visible"], items.map { |item| Nokogiri::HTML(item.at("description").text).text.strip })

    get forum_thread_feed_path(bootcamp.slug, bootcamp)
    assert_response :not_found
  end

  test "a feed with a token shows what its user sees, whoever is signed in" do
    moderator = create :user, roles: [:moderator]
    token = create :user_auth_token, user: moderator
    thread = create :forum_thread, category: Forum::Category.find(:building_moderators), title: "For moderators"
    create(:forum_post, thread:)
    sign_in! create(:user)

    get forum_feed_path
    assert_empty items

    get forum_feed_path(token: token.token)
    assert_equal(["For moderators"], items.map { |item| item.at("title").text })

    get forum_thread_feed_path(thread.slug, thread, token: token.token)
    assert_response :ok
  end

  test "an unknown token is a 401" do
    get forum_feed_path(token: "nope")

    assert_response :unauthorized
  end

  test "watching narrows the feed to the threads and lists the user watches" do
    user = create :user
    token = create :user_auth_token, user: user
    ruby = create :track, slug: "ruby", title: "Ruby"
    watched = create :forum_thread, title: "Watched thread"
    create :forum_post, thread: watched
    create :forum_thread_watch, user:, thread: watched
    in_list = create :forum_thread, track: ruby, title: "In a watched list"
    create :forum_post, thread: in_list
    create :forum_category_watch, user:, category: Forum::Category.find(:programming), track: ruby
    muted = create :forum_thread, track: ruby, title: "Muted"
    create :forum_post, thread: muted
    create :forum_thread_watch, user:, thread: muted, watching: false
    other = create :forum_thread, title: "Not watched"
    create :forum_post, thread: other

    get forum_feed_path(token: token.token, watching: "true")

    assert_equal(["In a watched list", "Watched thread"], items.map { |item| item.at("title").text })

    get forum_posts_feed_path(token: token.token, watching: "true")

    assert_equal(["In a watched list", "Watched thread"], items.map { |item| item.at("title").text })
  end

  test "watching without a token is a 401" do
    get forum_posts_feed_path(watching: "true")

    assert_response :unauthorized
  end

  test "a feed is a 404 while the forum is closed" do
    close_forum!

    get forum_feed_path

    assert_response :not_found
  end

  private
  def feed = Nokogiri::XML(response.body)
  def items = feed.css("item")
end
