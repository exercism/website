require "test_helper"

class ApplicationRecordTest < ActiveSupport::TestCase
  test "where_starts_with" do
    handles = %w[ihz ihzz ihzed iia ii ih-a ih9 ih99 ih0 ih Ihx zzz z9 a-b a-c a--d ab abc]
    handles.each { |handle| create :user, handle: }

    starting = ->(term) { User.where_starts_with(:handle, term).pluck(:handle).sort }

    assert_equal %w[ihz ihzed ihzz], starting.("ihz")
    assert_equal %w[ihz ihzed ihzz], starting.("IHZ")
    assert_equal %w[ih9 ih99], starting.("ih9")
    assert_equal %w[a--d a-b a-c], starting.("a-")
    assert_equal %w[ih-a], starting.("ih-")
    assert_equal %w[ih0], starting.("ih0")
    assert_equal %w[Ihx], starting.("ihx")
    assert_equal %w[z9 zzz], starting.("z")
    assert_equal %w[zzz], starting.("zz")
    assert_equal %w[ab abc], starting.("ab")
    assert_equal %w[Ihx], starting.("iHX")
    assert_empty starting.("")
    assert_empty starting.(nil)
    assert_empty starting.("ihq")
    assert_empty starting.("a%")
    assert_empty starting.("i_z")
  end

  test "prefix_upper_bound adds one to the last character" do
    assert_equal "ih{", ApplicationRecord.prefix_upper_bound("ihz")
    assert_equal "ih:", ApplicationRecord.prefix_upper_bound("ih9")
    assert_equal "ih.", ApplicationRecord.prefix_upper_bound("ih-")
    assert_equal "ih`", ApplicationRecord.prefix_upper_bound("ih_")
    assert_equal "ihb", ApplicationRecord.prefix_upper_bound("iha")
    assert_equal "ih\u00E9", ApplicationRecord.prefix_upper_bound("ih\u00E8")
    assert_equal "ih\u3042", ApplicationRecord.prefix_upper_bound("ih\u3041")
  end
end
