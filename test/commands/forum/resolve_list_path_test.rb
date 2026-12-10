require "test_helper"

class Forum::ResolveListPathTest < ActiveSupport::TestCase
  setup do
    @bugs = Forum::Category.find(:support)
    @area = Forum::Category.find(:support_translation)
    @plain = Forum::Category.find(:off_topic)
    @track = create :track, :random_slug
    @exercise = create :practice_exercise, track: @track, slug: "bob"
  end

  test "a category" do
    assert_list [@plain, nil, nil], %w[off-topic]
    assert_list [@bugs, nil, nil], %w[support]
  end

  test "an area comes after its category" do
    assert_list [@area, nil, nil], %w[support translation]
  end

  test "a track and an exercise, with or without an area" do
    assert_list [@bugs, @track, nil], ["support", @track.slug]
    assert_list [@bugs, @track, @exercise], ["support", @track.slug, "bob"]
    assert_list [@area, @track, nil], ["support", "translation", @track.slug]
    assert_list [@area, @track, @exercise], ["support", "translation", @track.slug, "bob"]
  end

  test "general is the list of threads about no track" do
    assert_list [@bugs, Forum::Thread::Filter::GENERAL, nil], %w[support general]
    assert_list [@area, Forum::Thread::Filter::GENERAL, nil], %w[support translation general]
  end

  test "a path that names nothing" do
    [
      %w[nope],
      ["off-topic", @track.slug],
      %w[support nope],
      ["support", @track.slug, "nope"],
      ["support", @track.slug, "bob", "more"],
      %w[support general bob],
      ["support", "translation", @track.slug, "bob", "more"],
      %w[translation]
    ].each do |segments|
      assert_nil Forum::ResolveListPath.(segments), segments.join("/")
    end
  end

  test "an inactive track has no list" do
    inactive = create :track, :random_slug, active: false

    assert_nil Forum::ResolveListPath.(["support", inactive.slug])
  end

  test "an area wins over a track with its slug, and the clash is reported" do
    create :track, slug: "translation"
    Sentry.expects(:capture_message).with(regexp_matches(/translation is also a track's slug/), anything)

    assert_list [@area, nil, nil], %w[support translation]
  end

  test "nothing is reported when no track takes the word" do
    Sentry.expects(:capture_message).never

    Forum::ResolveListPath.(%w[support translation general])
  end

  private
  def assert_list(expected, segments)
    list = Forum::ResolveListPath.(segments)

    assert_equal expected, [list.category, list.track, list.exercise], segments.join("/")
  end
end
