require "test_helper"

class Moderation::RetrieveReportedIdsTest < ActiveSupport::TestCase
  setup do
    create :user, :system
    @reporter = create :user, roles: [:staff]
  end

  test "has the records this user reported, whatever happened to the author" do
    trusted = create :forum_post, user: create(:user, roles: [:staff])
    untrusted = create :forum_post, user: create(:user, roles: [])
    unreported = create :forum_post
    Moderation::ReportContent.(trusted, @reporter, "Rude")
    Moderation::ReportContent.(untrusted, @reporter, "Spam")

    actual = Moderation::RetrieveReportedIds.([trusted, untrusted, unreported], @reporter)

    assert_equal [trusted.id, untrusted.id].sort, actual.sort
  end

  test "leaves out other people's reports" do
    post = create :forum_post, user: create(:user, roles: [:staff])
    Moderation::ReportContent.(post, create(:user, roles: [:staff]), "Rude")

    assert_empty Moderation::RetrieveReportedIds.([post], @reporter)
  end

  test "empty for a signed-out visitor" do
    assert_empty Moderation::RetrieveReportedIds.([create(:forum_post)], nil)
  end
end
