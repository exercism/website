require "test_helper"

class Forum::ResolveListPathTest < ActiveSupport::TestCase
  setup do
    @bugs = create :forum_category, slug: "bugs", track_specific: true
    @area = create :forum_category, slug: "translation", parent: @bugs
    @plain = create :forum_category, slug: "plain"
    @track = create :track, :random_slug
    @exercise = create :practice_exercise, track: @track, slug: "bob"
  end

  test "a category" do
    assert_list [@plain, nil, nil], %w[plain]
    assert_list [@bugs, nil, nil], %w[bugs]
  end

  test "an area comes after its category" do
    assert_list [@area, nil, nil], %w[bugs translation]
  end

  test "a track and an exercise, with or without an area" do
    assert_list [@bugs, @track, nil], ["bugs", @track.slug]
    assert_list [@bugs, @track, @exercise], ["bugs", @track.slug, "bob"]
    assert_list [@area, @track, nil], ["bugs", "translation", @track.slug]
    assert_list [@area, @track, @exercise], ["bugs", "translation", @track.slug, "bob"]
  end

  test "general is the list of threads about no track" do
    assert_list [@bugs, Forum::Thread::Filter::GENERAL, nil], %w[bugs general]
    assert_list [@area, Forum::Thread::Filter::GENERAL, nil], %w[bugs translation general]
  end

  test "a path that names nothing" do
    [
      %w[nope],
      ["plain", @track.slug],
      %w[bugs nope],
      ["bugs", @track.slug, "nope"],
      ["bugs", @track.slug, "bob", "more"],
      %w[bugs general bob],
      ["bugs", "translation", @track.slug, "bob", "more"],
      %w[translation]
    ].each do |segments|
      assert_nil Forum::ResolveListPath.(segments), segments.join("/")
    end
  end

  test "an area wins over a track with its slug, and the clash is reported" do
    create :track, slug: "translation"
    Sentry.expects(:capture_message).with(regexp_matches(/translation is also a track's slug/), anything)

    assert_list [@area, nil, nil], %w[bugs translation]
  end

  test "nothing is reported when no track takes the word" do
    Sentry.expects(:capture_message).never

    Forum::ResolveListPath.(%w[bugs translation general])
  end

  private
  def assert_list(expected, segments)
    list = Forum::ResolveListPath.(segments)

    assert_equal expected, [list.category, list.track, list.exercise], segments.join("/")
  end
end
