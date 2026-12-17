require "test_helper"

class Forum::BuildListPathSegmentsTest < ActiveSupport::TestCase
  test "no category is the list of all threads" do
    assert_empty Forum::BuildListPathSegments.(nil, track: "ruby")
  end

  test "a category and an area" do
    assert_equal %w[programming], Forum::BuildListPathSegments.(Forum::Category.find(:programming))
    assert_equal %w[support translation], Forum::BuildListPathSegments.(Forum::Category.find(:support_translation))
  end

  test "a track and an exercise, as records or slugs" do
    track = create :track, slug: "ruby"
    exercise = create :practice_exercise, track:, slug: "bob"
    programming = Forum::Category.find(:programming)

    assert_equal %w[programming ruby bob], Forum::BuildListPathSegments.(programming, track:, exercise:)
    assert_equal %w[programming ruby bob], Forum::BuildListPathSegments.(programming, track: "ruby", exercise: "bob")
    assert_equal %w[programming ruby], Forum::BuildListPathSegments.(programming, track: "ruby")
  end

  test "general has no exercise" do
    programming = Forum::Category.find(:programming)

    assert_equal %w[programming general], Forum::BuildListPathSegments.(programming, track: "general", exercise: "bob")
  end

  test "a category not about tracks ignores the track" do
    assert_equal %w[off-topic], Forum::BuildListPathSegments.(Forum::Category.find(:off_topic), track: "ruby")
  end

  test "a language in a category about languages" do
    translation = Forum::Category.find(:support_translation)

    assert_equal %w[support translation pt-BR], Forum::BuildListPathSegments.(translation, locale: "pt-BR")
    assert_equal %w[programming], Forum::BuildListPathSegments.(Forum::Category.find(:programming), locale: "pt-BR")
  end
end
