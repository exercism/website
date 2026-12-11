require "test_helper"

class Forum::ResolveListPathTest < ActiveSupport::TestCase
  setup do
    @bugs = Forum::Category.find(:support)
    @area = Forum::Category.find(:support_translation)
    @content = Forum::Category.find(:support_content)
    @programming = Forum::Category.find(:programming)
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

  test "a track and an exercise, in a category or an area about tracks" do
    assert_list [@programming, @track, nil], ["programming", @track.slug]
    assert_list [@programming, @track, @exercise], ["programming", @track.slug, "bob"]
    assert_list [@content, @track, nil], ["support", "exercises-and-content", @track.slug]
    assert_list [@content, @track, @exercise], ["support", "exercises-and-content", @track.slug, "bob"]
  end

  test "general is the list of threads about no track" do
    assert_list [@programming, Forum::Thread::Filter::GENERAL, nil], %w[programming general]
    assert_list [@content, Forum::Thread::Filter::GENERAL, nil], %w[support exercises-and-content general]
  end

  test "a locale comes after an area about languages" do
    list = Forum::ResolveListPath.(%w[support translation pt-BR])

    assert_equal [@area, nil, "pt-BR"], [list.category, list.track, list.locale]
  end

  test "an area's old slug finds it, and says so" do
    list = Forum::ResolveListPath.(["support", "content", @track.slug])

    assert_equal [@content, @track], [list.category, list.track]
    assert list.old_slug
    refute Forum::ResolveListPath.(%w[support exercises-and-content]).old_slug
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
      %w[translation],
      ["support", @track.slug],
      ["support", "translation", @track.slug],
      %w[support translation en],
      %w[support translation pt-br],
      %w[support translation pt-BR more],
      %w[support questions general],
      %w[programming pt-BR]
    ].each do |segments|
      assert_nil Forum::ResolveListPath.(segments), segments.join("/")
    end
  end

  test "an inactive track has no list" do
    inactive = create :track, :random_slug, active: false

    assert_nil Forum::ResolveListPath.(["programming", inactive.slug])
  end

  test "an area wins over a track with its slug, and the clash is reported" do
    create :track, slug: "translation"
    Sentry.expects(:capture_message).with(regexp_matches(/translation is also a track's slug/), anything)

    assert_list [@area, nil, nil], %w[support translation]
  end

  test "nothing is reported when no track takes the word" do
    Sentry.expects(:capture_message).never

    Forum::ResolveListPath.(%w[support exercises-and-content general])
  end

  private
  def assert_list(expected, segments)
    list = Forum::ResolveListPath.(segments)

    assert_equal expected, [list.category, list.track, list.exercise], segments.join("/")
  end
end
