require "test_helper"

class LinkTitle::FetchForContentTest < ActiveSupport::TestCase
  test "fetches the titles of a post's bare links and renders it again" do
    post = create :forum_post, content_markdown: "Read https://example.com/a and [this](https://example.com/b)"
    LinkTitle::FetchRemote.expects(:call).with("https://example.com/a").returns("Page A")
    LinkTitle::FetchRemote.expects(:call).with("https://example.com/b").never
    updated_at = post.updated_at

    LinkTitle::FetchForContent.(post)

    assert_includes post.reload.content_html, ">Page A</a>"
    assert_equal updated_at, post.updated_at
  end

  test "renders a message again" do
    message = create :conversation_message, content_markdown: "https://example.com/a"
    LinkTitle::FetchRemote.expects(:call).returns("Page A")

    LinkTitle::FetchForContent.(message)

    assert_includes message.reload.content_html, ">Page A</a>"
  end

  test "leaves the post alone if nothing was fetched" do
    create :link_title, url: "https://example.com/a", title: "Page A"
    post = create :forum_post, content_markdown: "https://example.com/a"
    LinkTitle::FetchRemote.expects(:call).never
    post.expects(:render_content_html!).never

    LinkTitle::FetchForContent.(post)
  end

  test "fetches at most ten links" do
    post = create :forum_post, content_markdown: (1..12).map { |n| "https://example.com/#{n}" }.join("\n\n")
    LinkTitle::FetchRemote.expects(:call).times(10).returns("A page")

    LinkTitle::FetchForContent.(post)
  end

  test "skips links in code" do
    post = create :forum_post, content_markdown: "```\nhttps://example.com/a\n```"
    LinkTitle::FetchRemote.expects(:call).never

    LinkTitle::FetchForContent.(post)
  end

  test "defer queues the job for content with a link" do
    post = create :forum_post, content_markdown: "See https://example.com"

    assert_enqueued_with(job: MandateJob, args: ["LinkTitle::FetchForContent", post]) do
      LinkTitle::FetchForContent.defer(post)
    end
  end

  test "defer queues nothing for content without a link" do
    post = create :forum_post, content_markdown: "No links here"

    assert_no_enqueued_jobs(only: MandateJob) do
      assert_nil LinkTitle::FetchForContent.defer(post)
    end
  end
end
