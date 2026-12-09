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

    unwatch_url = html[%r{href="([^"]+/unwatch\?[^"]*)"}, 1].gsub("&amp;", "&")
    assert_equal Exercism::Routes.forum_thread_unwatch_path(thread.slug, thread), URI(unwatch_url).path
    token = Rack::Utils.parse_query(URI(unwatch_url).query)["token"]
    read = Forum::UnwatchToken.read(token)
    assert_equal [user, thread, nil], [read.user, read.thread, read.category]
  end

  test "a new thread in a watched category" do
    user = create :user
    category = Forum::Category.find(:support_questions)
    thread = create(:forum_thread, title: "Hello", category:)
    post = create(:forum_post, thread:, number: 1)
    notification = create(:forum_post_notification, user:, params: { post:, watched_category_key: category.key }, status: :unread)

    email = NotificationsMailer.with(notification:).forum_post

    assert_equal "New thread in Questions: Hello", email.subject
    html = email.html_part.body.to_s
    assert_includes html, "because you watch Questions on the forum."

    unwatch_url = html[%r{href="([^"]+/unwatch\?[^"]*)"}, 1].gsub("&amp;", "&")
    token = Rack::Utils.parse_query(URI(unwatch_url).query)["token"]
    assert_equal category, Forum::UnwatchToken.read(token).category
  end
end
