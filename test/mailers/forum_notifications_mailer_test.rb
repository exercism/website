require "test_helper"

class ForumNotificationsMailerTest < ActionMailer::TestCase
  test "a new post in a watched thread" do
    user = create :user
    author = create :user, handle: "alice"
    thread = create :forum_thread, title: "Loops in Ruby?"
    post = create(:forum_post, thread:, user: author, number: 2, content_markdown: "Try **each** & see")
    notification = create(:forum_post_notification, user:, params: { post: }, status: :unread)

    email = NotificationsMailer.with(notification:).forum_post

    assert_equal [user.email], email.to
    assert_equal "New post in “Loops in Ruby?”", email.subject
    html = email.html_part.body.to_s
    assert_includes html, "@alice posted in the “Loops in Ruby?” thread."
    assert_includes html, "There&#39;s a new post in a thread you&#39;re following."
    assert_includes html, "Try each &amp; see"
    assert_includes html, "View thread"
    assert_includes html, notification.url.gsub("&", "&amp;")
    assert_includes html, "You&#39;re getting this email because you watch this thread."
    assert_includes html, "we&#39;ll wait until you&#39;ve read the thread"
    assert_includes html, "key=email_on_forum_post_notification"
    text = email.text_part.body.to_s
    assert_includes text, "There's a new post in a thread you're following."
    assert_includes text, "@alice posted in the “Loops in Ruby?” thread."
    assert_includes text, "Unwatch: http"
    assert_includes text, "Try each & see"
    assert_includes text, "You're getting this email because you watch this thread."

    read = Forum::UnwatchToken.read(unwatch_token(html))
    assert_equal [user, thread, nil], [read.user, read.thread, read.category]
    assert_equal Exercism::Routes.forum_thread_path(thread.slug, thread), URI(unwatch_url(html)).path
  end

  test "a new thread in a watched category" do
    user = create :user
    author = create :user, handle: "alice"
    category = Forum::Category.find(:support_questions)
    thread = create(:forum_thread, title: "Hello?", category:)
    create(:forum_post, thread:, user: author, number: 1, content_markdown: "Is this thing on?")
    notification = create(:forum_thread_notification, user:, params: { thread:, watched_category_key: "support" },
      status: :unread)

    email = NotificationsMailer.with(notification:).forum_thread

    assert_equal "alice started a new thread titled “Hello?” in Questions", email.subject
    html = email.html_part.body.to_s
    assert_includes html, "@alice started a new thread titled “Hello?” in “Questions”."
    assert_includes html, "New thread in “Bugs, problems and questions”."
    assert_includes html, "Is this thing on?"
    assert_includes html, "because you watch “Bugs, problems and questions” on the forum."
    assert_includes html, "key=email_on_forum_thread_notification"
    assert_equal Forum::Category.find(:support), Forum::UnwatchToken.read(unwatch_token(html)).category
  end

  test "a new thread in a watched track's list names the list, and its unwatch link stops that watch" do
    track = create :track, title: "Ruby"
    thread = create(:forum_thread, category: Forum::Category.find(:programming), track:)
    create(:forum_post, thread:, number: 1)
    create(:forum_category_watch, category: thread.category, track:)
    Forum::Thread::Notify.(thread)

    email = NotificationsMailer.with(notification: User::Notification.sole).forum_thread

    html = email.html_part.body.to_s
    assert_includes html, "New thread in “Programming › Ruby”."
    assert_includes html, "because you watch “Programming › Ruby” on the forum."
    read = Forum::UnwatchToken.read(unwatch_token(html))
    assert_equal [thread.category, { track_id: track.id }], [read.category, read.filter]
  end

  test "a mention" do
    user = create :user
    author = create :user, handle: "alice"
    thread = create :forum_thread, title: "Loops in Ruby"
    post = create(:forum_post, thread:, user: author, number: 2)
    notification = create(:forum_mention_notification, user:, params: { post: }, status: :unread)

    email = NotificationsMailer.with(notification:).forum_mention

    assert_equal "alice mentioned you in “Loops in Ruby”", email.subject
    html = email.html_part.body.to_s
    assert_includes html, "@alice mentioned you in the “Loops in Ruby” thread."
    assert_includes html, "You were mentioned on the forum."
    assert_includes html, "View thread"
    assert_includes html, "because alice mentioned you on the forum."
    assert_includes html, "key=email_on_forum_mention_notification"
    refute_includes html, "unwatch="
    refute_includes email.text_part.body.to_s, "Unwatch"
  end

  test "the unwatch link keeps the person's locale" do
    with_published_translations(hu: { backend: {} }) do
      user = create(:user).tap { |u| u.update!(locale: "hu") }
      thread = create :forum_thread
      post = create(:forum_post, thread:, number: 2)
      notification = create(:forum_post_notification, user:, params: { post: }, status: :unread)

      html = NotificationsMailer.with(notification:).forum_post.html_part.body.to_s

      assert_includes html, "https://test.exercism.org/hu/forum/t/#{thread.slug}/#{thread.id}?unwatch="
    end
  end

  test "forum emails hide spoilers and details blocks" do
    user = create :user
    thread = create :forum_thread
    content_markdown = "The answer is [spoiler]forty-two[/spoiler].\n\n<details><summary>Hint</summary>\n\nuse a loop\n\n</details>"
    post = create(:forum_post, thread:, number: 2, content_markdown:)
    opening_post = create(:forum_post, thread: create(:forum_thread), number: 1, content_markdown:)

    emails = [
      NotificationsMailer.with(notification: create(:forum_post_notification, user:, params: { post: })).forum_post,
      NotificationsMailer.with(notification: create(:forum_mention_notification, user:, params: { post: })).forum_mention,
      NotificationsMailer.with(notification: create(:forum_thread_notification, user:,
        params: { thread: opening_post.thread, watched_category_key: "support" })).forum_thread
    ]

    emails.each do |email|
      [email.html_part.body.to_s, email.text_part.body.to_s].each do |body|
        assert_includes body, "The answer is (spoiler hidden, view it on Exercism)."
        refute_includes body, "forty-two"
        refute_includes body, "Hint"
        refute_includes body, "use a loop"
      end
    end
  end

  private
  def unwatch_url(html) = html[/href="([^"]+\?unwatch=[^"]*)"/, 1].gsub("&amp;", "&")
  def unwatch_token(html) = Rack::Utils.parse_query(URI(unwatch_url(html)).query)["unwatch"]
end
