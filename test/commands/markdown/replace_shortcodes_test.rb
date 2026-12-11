require "test_helper"

class Markdown::ReplaceShortcodesTest < ActiveSupport::TestCase
  test "turns known shortcodes into emoji" do
    assert_equal "Thanks 🙂 👍 🚀", Markdown::ReplaceShortcodes.("Thanks :slight_smile: :+1: :rocket:")
  end

  test "turns shortcodes written next to each other into emoji" do
    assert_equal "🎉🚀", Markdown::ReplaceShortcodes.(":tada::rocket:")
  end

  test "leaves unknown shortcodes and colons in other text alone" do
    text = "Foo::x::Bar :not_an_emoji: 12:30:45 a:rocket:"

    assert_equal text, Markdown::ReplaceShortcodes.(text)
  end

  test "adds a Discourse skin tone" do
    assert_equal "👋🏼", Markdown::ReplaceShortcodes.(":wave:t3:")
  end

  test "escapes the text around the shortcodes" do
    assert_equal "&lt;b&gt; 🚀 &amp;", Markdown::ReplaceShortcodes.("<b> :rocket: &")
  end

  test "turns a track shortcode into the track's icon" do
    track = create :track, slug: "ruby", title: "Ruby"

    assert_equal %(I like <img src="#{track.icon_url}" alt="Ruby" title="Ruby" class="lang-icon">),
      Markdown::ReplaceShortcodes.("I like :lang-ruby:")
  end

  test "leaves an unknown track's shortcode alone" do
    create :track, slug: "ruby"

    assert_equal ":lang-nope:", Markdown::ReplaceShortcodes.(":lang-nope:")
  end

  test "drops track icons and keeps emoji as text" do
    create :track, slug: "ruby"

    assert_equal "Ship <it> 🚀 in Rails", Markdown::ReplaceShortcodes.("Ship <it> :rocket: in :lang-ruby: Rails", as: :text)
  end

  test "sees a track that was added since the icons were cached" do
    create :track, slug: "ruby"
    Markdown::ReplaceShortcodes.(":lang-ruby:")
    create :track, slug: "go", title: "Go"

    assert_includes Markdown::ReplaceShortcodes.(":lang-go:"), %(alt="Go")
  end
end
