require "test_helper"

class Forum::SerializeCategoriesTest < ActiveSupport::TestCase
  test "nests subcategories under their parents, in order" do
    create :forum_thread, category: Forum::Category.find(:bugs_translation)

    result = Forum::SerializeCategories.(Forum::Category.all)

    assert_equal(%w[announcements-and-behind-the-scenes programming bugs-and-problems building-exercism off-topic bootcamp],
      result.map { |c| c[:slug] })
    bugs = result.find { |c| c[:id] == "bugs" }
    assert_equal({
      id: "bugs_translation", slug: "translation", path: "bugs-and-problems/translation", name: "Translation",
      description: "Translating Exercism, and problems with translations.",
      parent_id: "bugs", threads_count: 1, audience: :everyone,
      is_moderators_only_threads: false, is_track_specific: true
    }, bugs[:subcategories].first)
    assert_equal "Something on Exercism is broken.", bugs[:description]
    assert_empty result.last[:subcategories]
    assert_equal :bootcamp, result.last[:audience]
  end

  test "leaves out the subcategories that aren't given" do
    result = Forum::SerializeCategories.([Forum::Category.find(:building), Forum::Category.find(:building_moderators)])

    assert_equal(["building_moderators"], result.first[:subcategories].map { |c| c[:id] })
  end
end
