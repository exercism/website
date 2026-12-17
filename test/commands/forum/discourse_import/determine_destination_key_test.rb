require "test_helper"

class Forum::DiscourseImport::DetermineDestinationKeyTest < ActiveSupport::TestCase
  test "a category named in the settings" do
    assert_equal "announcements", Forum::DiscourseImport::DetermineDestinationKey.("exercism/announcements")
    assert_nil Forum::DiscourseImport::DetermineDestinationKey.("staff")
  end

  test "a track's category goes to Programming" do
    assert_equal "programming", Forum::DiscourseImport::DetermineDestinationKey.("programming/ruby")
  end

  test "a subcategory falls back to its parent's wildcard" do
    assert_equal "support_other", Forum::DiscourseImport::DetermineDestinationKey.("support/something-new")
  end

  test "anything else is unmapped" do
    assert_equal :unmapped, Forum::DiscourseImport::DetermineDestinationKey.("brand-new")
    assert_equal :unmapped, Forum::DiscourseImport::DetermineDestinationKey.("brand-new/child")
  end
end
