require "test_helper"

class Forum::DiscourseImport::ConvertMarkdownTest < ActiveSupport::TestCase
  # Answers with a copy for the SHA1s it knows, as Forum::DiscourseImport::Uploads
  # does: images in `urls`, and other files in `files`.
  class FakeUploads
    attr_reader :asked

    def initialize(urls, files = {})
      @urls = urls
      @files = files
      @asked = []
    end

    def find(digest)
      asked << digest
      return Forum::DiscourseImport::Uploads::Copy.new(url: @urls[digest], image: true) if @urls.key?(digest)

      Forum::DiscourseImport::Uploads::Copy.new(url: @files[digest], image: false) if @files.key?(digest)
    end
  end

  # From Discourse's own tests of Upload.sha1_from_short_url.
  SHA1 = "bda2c513e1da04f7b4e99230851ea2aafeb8cc4e".freeze
  SHORT_URL = "upload://r3AYqESanERjladb4vBB7VsMBm6.png".freeze

  test "leaves plain markdown alone" do
    raw = "# Hello\n\nSome **bold** text and a [link](https://example.com).\n\n- a\n- b"

    assert_equal raw, convert(raw)
  end

  test "turns a quote into an attributed blockquote" do
    raw = "[quote=\"alice, post:3, topic:12\"]\nFirst line\n\nSecond line\n[/quote]\n\nI agree."

    assert_equal "@alice wrote:\n> First line\n>\n> Second line\n\nI agree.", convert(raw).strip
  end

  test "keeps a quote with no author as a blockquote" do
    assert_equal "> Just this", convert("[quote]Just this[/quote]").strip
  end

  test "nests quotes" do
    raw = "[quote=\"bob, post:2, topic:1\"]\nOuter\n[quote=\"alice, post:1, topic:1\"]\nInner\n[/quote]\n[/quote]"

    assert_equal "@bob wrote:\n> Outer\n>\n> @alice wrote:\n> > Inner", convert(raw).strip
  end

  test "turns details into a details block" do
    raw = "[details=\"Spoiler\"]\nThe answer is 42\n[/details]"

    assert_equal "<details>\n<summary>Spoiler</summary>\n\nThe answer is 42\n\n</details>", convert(raw).strip
  end

  test "points an uploaded image at our copy and drops its size" do
    uploads = FakeUploads.new(SHA1 => "https://exercism.org/uploads/1")

    assert_equal "![screenshot](https://exercism.org/uploads/1)", convert("![screenshot|690x388](#{SHORT_URL})", uploads)
    assert_equal [SHA1], uploads.asked
  end

  test "reads the SHA1 from a short URL with leading zeros" do
    uploads = FakeUploads.new({})
    convert("![x](upload://1Eg9p8rrCURq4T3a6iJUk0ri6.png)", uploads)

    assert_equal ["0000c513e1da04f7b4e99230851ea2aafeb8cc4e"], uploads.asked
  end

  test "points full upload URLs and optimized images at our copy" do
    uploads = FakeUploads.new(SHA1 => "https://exercism.org/uploads/1")
    raw = "![a](https://forum.exercism.org/uploads/default/original/2X/b/#{SHA1}.png) " \
          "![b](/uploads/default/optimized/2X/b/#{SHA1}_2_690x388.png)"

    assert_equal "![a](https://exercism.org/uploads/1) ![b](https://exercism.org/uploads/1)", convert(raw, uploads)
  end

  test "keeps the alt text of an image we have no copy of" do
    assert_equal "Before diagram after", convert("Before ![diagram|500x300](#{SHORT_URL}) after")
  end

  test "keeps the name of an attachment" do
    assert_equal "Here: report.pdf (12 KB)", convert("Here: [report.pdf|attachment](upload://abc123.pdf) (12 KB)")
  end

  test "links to an attachment we have a copy of" do
    uploads = FakeUploads.new({}, SHA1 => "https://exercism.org/uploads/2")

    assert_equal "Here: [report.pdf](https://exercism.org/uploads/2) (12 KB)",
      convert("Here: [report.pdf|attachment](#{SHORT_URL}) (12 KB)", uploads)
  end

  test "links to a video, which isn't an image" do
    uploads = FakeUploads.new({}, SHA1 => "https://exercism.org/uploads/2")

    assert_equal "[demo](https://exercism.org/uploads/2)", convert("![demo|video](#{SHORT_URL})", uploads)
  end

  test "turns a poll into its options and final results" do
    raw = "Vote!\n\n[poll type=regular results=always chartType=bar]\n# Which track next?\n* Rust\n* Go :smile:\n[/poll]\n\nThanks"
    polls = [{
      name: "poll", results: 0, voters: 5,
      options: [{ html: "Rust", votes: 3 }, { html: %(Go <img src="/x.png" class="emoji" alt=":smile:">), votes: 2 }]
    }]

    assert_equal <<~MARKDOWN.strip, convert(raw, polls:)
      Vote!

      **Poll from the old forum (closed)**

      Which track next?

      - Rust: 3 votes (60%)
      - Go 😄: 2 votes (40%)

      5 people voted.

      Thanks
    MARKDOWN
  end

  test "matches each poll by its name, and hides results only staff could see" do
    raw = "[poll name=first]\n* A\n[/poll]\n[poll name=second results=staff_only]\n* B\n[/poll]"
    polls = [
      { name: "second", results: 3, voters: 1, options: [{ html: "B", votes: 1 }] },
      { name: "first", results: 0, voters: 1, options: [{ html: "A &amp; more", votes: 1 }] }
    ]

    assert_equal "**Poll from the old forum (closed)**\n\n- A & more: 1 vote (100%)\n\n1 person voted.\n\n" \
                 "**Poll from the old forum (closed)**\n\n- B", convert(raw, polls:)
  end

  test "lists a poll's options without results when the poll isn't known" do
    assert_equal "**Poll from the old forum (closed)**\n\n- Yes\n- No", convert("[poll]\n- Yes\n- No\n[/poll]")
  end

  test "points an upload in HTML at our copy" do
    uploads = FakeUploads.new(SHA1 => "https://exercism.org/uploads/1")

    assert_equal '<img src="https://exercism.org/uploads/1" width="200">', convert(%(<img src="#{SHORT_URL}" width="200">), uploads)
  end

  test "drops the size from other images" do
    assert_equal "![logo](https://example.com/logo.png)", convert("![logo|100x100, 50%](https://example.com/logo.png)")
  end

  test "turns known emoji shortcodes into emoji" do
    assert_equal "Thanks 🙂 👋 :not_an_emoji:", convert("Thanks :slight_smile: :wave:t3: :not_an_emoji:")
  end

  test "leaves code alone" do
    raw = "```ruby\n[quote]x[/quote] :smile: #{SHORT_URL}\n```\n\nInline `[details]y[/details]` too."

    assert_equal raw, convert(raw)
  end

  private
  def convert(raw, uploads = FakeUploads.new({}), polls: []) = Forum::DiscourseImport::ConvertMarkdown.(raw, uploads, polls:)
end
