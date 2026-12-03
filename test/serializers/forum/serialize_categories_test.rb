require "test_helper"

class Forum::SerializeCategoriesTest < ActiveSupport::TestCase
  test "nests subcategories under their parents, in order" do
    second = create :forum_category, slug: "support", name: "Support", position: 2
    first = create :forum_category, slug: "programming", name: "Programming", position: 1, description: "Code"
    child = create :forum_category, slug: "ruby", name: "Ruby", parent: first

    result = Forum::SerializeCategories.(Forum::Category.all)

    assert_equal(%w[programming support], result.map { |c| c[:slug] })
    assert_equal({
      id: child.id, slug: "ruby", path: "programming/ruby", name: "Ruby", description: nil,
      parent_id: first.id, threads_count: 0, is_staff_only: false,
      is_moderators_only_threads: false, is_track_specific: false
    }, result.first[:subcategories].first)
    assert_equal "Code", result.first[:description]
    assert_empty result.last[:subcategories]
    assert_equal second.id, result.last[:id]
  end
end
