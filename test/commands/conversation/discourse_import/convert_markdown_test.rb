require "test_helper"

class Conversation::DiscourseImport::ConvertMarkdownTest < ActiveSupport::TestCase
  # Stands in for Conversation::DiscourseImport::Uploads.
  class FakeUploads
    def initialize(urls) = @urls = urls
    def url_for(digest) = @urls[digest]
  end

  SHA1 = "1a5c2c3e00303011b167173c834a46f6f60926f2".freeze

  def convert(raw, urls = {}) = Conversation::DiscourseImport::ConvertMarkdown.(raw, FakeUploads.new(urls))

  test "a quote becomes a blockquote with its author" do
    raw = "[quote=\"alice, post:3, topic:12\"]\nFirst line\n\nSecond line\n[/quote]\nI agree"

    assert_equal "@alice wrote:\n> First line\n>\n> Second line\n\nI agree", convert(raw)
  end

  test "nested quotes nest" do
    raw = "[quote=\"bob\"]\n[quote=\"alice\"]\nInner\n[/quote]\nOuter\n[/quote]"

    assert_equal "@bob wrote:\n> @alice wrote:\n> > Inner\n>\n> Outer", convert(raw)
  end

  test "details become a details block" do
    raw = "[details=\"Spoiler\"]\nThe answer is 42\n[/details]"

    assert_equal "<details>\n<summary>Spoiler</summary>\n\nThe answer is 42\n\n</details>", convert(raw)
  end

  test "a poll keeps its options as a list" do
    assert_equal "* Yes\n* No", convert("[poll type=regular]\n* Yes\n* No\n[/poll]")
  end

  test "an uploaded image points to our copy, without its size" do
    raw = "![screenshot|690x388](upload://3LbToXwqxlqS5mpSGnox9Sut0Fc.png)"

    assert_equal "![screenshot](https://example.com/copy.png)", convert(raw, SHA1 => "https://example.com/copy.png")
  end

  test "an upload by its full path points to our copy" do
    raw = "<img src=\"/uploads/default/original/1X/#{SHA1}.png\">"

    assert_equal "<img src=\"https://example.com/copy.png\">", convert(raw, SHA1 => "https://example.com/copy.png")
  end

  test "an upload with no copy becomes its name" do
    assert_equal "screenshot", convert("![screenshot|690x388](upload://3LbToXwqxlqS5mpSGnox9Sut0Fc.png)")
    assert_equal "report.pdf", convert("[report.pdf|attachment](upload://3LbToXwqxlqS5mpSGnox9Sut0Fc.pdf)")
  end

  test "images on other sites stay as they are" do
    assert_equal "![cat](https://example.com/cat.png)", convert("![cat](https://example.com/cat.png)")
  end

  test "emoji shortcodes become emoji" do
    assert_equal "Thanks 🙂 👋 :not_an_emoji:", convert("Thanks :slight_smile: :wave:t2: :not_an_emoji:")
  end

  test "code is left alone" do
    raw = "```\n[quote]x[/quote] :smile:\n```\nand `:smile:`"

    assert_equal raw, convert(raw)
  end
end
