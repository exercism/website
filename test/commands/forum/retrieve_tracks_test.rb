require "test_helper"

class Forum::RetrieveTracksTest < ActiveSupport::TestCase
  test "serializes the active tracks by title" do
    ruby = create :track, :random_slug, title: "Ruby"
    elixir = create :track, :random_slug, title: "Elixir"
    create :track, :random_slug, title: "Abandoned", active: false

    assert_equal Forum::SerializeTracks.([elixir, ruby]), Forum::RetrieveTracks.()
  end

  test "keeps one copy for 12 hours" do
    ruby = create :track, :random_slug, title: "Ruby"
    assert_equal [ruby.slug], Forum::RetrieveTracks.().pluck(:slug)

    go = create :track, :random_slug, title: "Go"
    travel 11.hours
    assert_equal [ruby.slug], Forum::RetrieveTracks.().pluck(:slug)

    travel 2.hours
    assert_equal [go.slug, ruby.slug], Forum::RetrieveTracks.().pluck(:slug)
  end
end
