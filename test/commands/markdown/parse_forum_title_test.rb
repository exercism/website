require "test_helper"

class Markdown::ParseForumTitleTest < ActiveSupport::TestCase
  test "renders a title as escaped text with emoji and track icons" do
    track = create :track, slug: "ruby", title: "Ruby"

    assert_equal %(Is &lt;em&gt; **bold**? 🤔 <img src="#{track.icon_url}" alt="Ruby" title="Ruby" class="lang-icon">),
      Markdown::ParseForumTitle.("Is <em> **bold**? :thinking: :lang-ruby:")
  end

  test "gives plain text without the track shortcodes" do
    create :track, slug: "ruby"

    assert_equal "Learning 🚀 fast", Markdown::ParseForumTitle.("Learning :lang-ruby: :rocket: fast", plain_text: true)
  end
end
