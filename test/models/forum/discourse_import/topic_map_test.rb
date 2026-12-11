require "test_helper"

class Forum::DiscourseImport::TopicMapTest < ActiveSupport::TestCase
  test "reads each topic's category, track and exercise" do
    map = Forum::DiscourseImport::TopicMap.new(DiscourseImportHelpers::DISCOURSE_TOPIC_MAP)

    entry = map[900]
    assert_equal "support_content", entry.category_key
    assert_equal "ruby", entry.track_slug
    assert_equal "two-fer", entry.exercise_slug
    assert_nil map[903].track_slug
    assert_nil map[1]
  end

  test "every category in the real topic map is one of ours" do
    keys = Forum::DiscourseImport::TopicMap.new.category_keys

    assert_includes keys, "programming"
    assert_empty(keys.reject { |key| Forum::Category.find_by(key:) })
  end
end
