require "test_helper"

class Forum::Post::RenderMentionsTest < ActiveSupport::TestCase
  test "links a user with a profile to their profile" do
    user = create :user, handle: "alice"
    create :user_profile, user: user

    html = Forum::Post::RenderMarkdown.("Thanks @alice!")

    assert_equal %(<p>Thanks <a href="#{Exercism::Routes.profile_url(user)}" class="mention">@alice</a>!</p>\n), html
  end

  test "bolds a user without a profile" do
    create :user, handle: "bob"

    html = Forum::Post::RenderMarkdown.("Thanks @bob")

    assert_equal %(<p>Thanks <strong class="mention">@bob</strong></p>\n), html
  end

  test "leaves unknown handles as text" do
    assert_equal "<p>Thanks @nobody-here</p>\n", Forum::Post::RenderMarkdown.("Thanks @nobody-here")
  end

  test "matches handles case-insensitively and shows the real casing" do
    create :user, handle: "ErikSchierboom"

    html = Forum::Post::RenderMarkdown.("Hi @erikschierboom")

    assert_equal %(<p>Hi <strong class="mention">@ErikSchierboom</strong></p>\n), html
  end

  test "skips mentions in inline code and code blocks" do
    create :user, handle: "bob"

    html = Forum::Post::RenderMarkdown.("Use `@bob` here\n\n```\n@bob\n```")

    refute_includes html, "mention"
    assert_includes html, "<code>@bob</code>"
  end

  test "skips mentions in links and email addresses" do
    create :user, handle: "bob"
    create :user, handle: "example"

    html = Forum::Post::RenderMarkdown.("[ask @bob](https://example.com) or mail me@example.com")

    refute_includes html, "mention"
  end

  test "skips disabled users" do
    create :user, handle: "gone", moderation_status: :disabled

    assert_equal "<p>Hi @gone</p>\n", Forum::Post::RenderMarkdown.("Hi @gone")
  end

  test "mentions the system user but not the ghost user" do
    create :user, :system, handle: "exercism-agent"
    create :user, :ghost, handle: "exercism-ghost"

    html = Forum::Post::RenderMarkdown.("Hi @exercism-agent and @exercism-ghost")
    assert_includes html, ">@exercism-agent<"
    refute_includes html, 'mention">@exercism-ghost'
  end

  test "escapes the text around mentions" do
    create :user, handle: "bob"

    html = Forum::Post::RenderMarkdown.("@bob 1 &lt; 2")

    assert_equal %(<p><strong class="mention">@bob</strong> 1 &lt; 2</p>\n), html
  end

  test "looks users up in one query" do
    create :user, handle: "alice"
    create :user, handle: "bob"
    html = Markdown::Parse.("@alice @bob @alice @carol", strip_h1: false)

    assert_queries_count(2) { Forum::Post::RenderMentions.(html) }
  end
end
