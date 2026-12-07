require "test_helper"

class ForumPostMailerTest < ActionMailer::TestCase
  test "a reply in a watched thread" do
    user = create :user
    author = create :user, handle: "alice"
    thread = create :forum_thread, title: "Loops in Ruby"
    post = create(:forum_post, thread:, user: author, number: 2, content_markdown: "Try **each** & see")
    notification = create(:forum_post_notification, user:, params: { post: }, status: :unread)

    email = NotificationsMailer.with(notification:).forum_post

    assert_equal [user.email], email.to
    assert_equal "New reply in Loops in Ruby", email.subject
    html = email.html_part.body.to_s
    assert_includes html, "alice replied in Loops in Ruby:"
    assert_includes html, "Try each &amp; see"
    assert_includes html, "View thread"
    assert_includes html, notification.url.gsub("&", "&amp;")
    assert_includes html, "You&#39;re getting this email because you watch this thread."
    assert_includes email.text_part.body.to_s, "Unwatch: http"

    token = Rack::Utils.parse_query(URI(html[%r{href="([^"]+/forum/unwatch[^"]*)"}, 1].gsub("&amp;", "&")).query)["token"]
    read = Forum::UnwatchToken.read(token)
    assert_equal [user, thread, nil], [read.user, read.thread, read.category]
  end

  test "a new thread in a watched category" do
    user = create :user
    category = create :forum_category, name: "Using Exercism"
    thread = create(:forum_thread, title: "Hello", category:)
    post = create(:forum_post, thread:, number: 1)
    notification = create(:forum_post_notification, user:, params: { post:, watched_category: category }, status: :unread)

    email = NotificationsMailer.with(notification:).forum_post

    assert_equal "New thread in Using Exercism: Hello", email.subject
    assert_includes email.html_part.body.to_s, "because you watch Using Exercism on the forum."
  end
end
