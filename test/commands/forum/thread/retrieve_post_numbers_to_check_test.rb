require "test_helper"

class Forum::Thread::RetrievePostNumbersToCheckTest < ActiveSupport::TestCase
  test "finds flagged posts, posts by authors in purgatory and reported posts, in order" do
    create :user, :system
    thread = create :forum_thread
    create(:forum_post, thread:)
    reported = create :forum_post, thread:, user: create(:user, roles: [:staff])
    flagged = create :forum_post, thread:, moderation_status: :flagged
    create(:forum_post, thread:)
    in_purgatory = create :forum_post, thread:, user: create(:user, moderation_status: :purgatory)
    Moderation::ReportContent.(reported, create(:user, roles: [:staff]), "Rude")

    assert_equal [reported.number, flagged.number, in_purgatory.number], Forum::Thread::RetrievePostNumbersToCheck.(thread)
  end

  test "finds them on every page" do
    thread = create :forum_thread
    (Forum::Post::PER_PAGE + 1).times { create(:forum_post, thread:) }
    last = create :forum_post, thread:, moderation_status: :flagged

    assert_equal [last.number], Forum::Thread::RetrievePostNumbersToCheck.(thread)
  end

  test "leaves out posts waiting for Jev, deleted posts, other threads and closed reports" do
    create :user, :system
    thread = create :forum_thread
    create :forum_post, thread:, number: 1, deleted_at: Time.current, moderation_status: :flagged
    create :forum_post, thread:, moderation_status: :unclassified, user: create(:user, moderation_status: :purgatory)
    create :forum_post, thread:, moderation_status: :unchecked_presume_unsafe
    create :forum_post, moderation_status: :flagged
    approved = create :forum_post, thread:, user: create(:user, roles: [:staff])
    Moderation::ReportContent.(approved, create(:user, roles: [:staff]), "Rude")
    Moderation::ApprovePost.(approved, create(:user, roles: [:moderator]))

    assert_empty Forum::Thread::RetrievePostNumbersToCheck.(thread)
  end

  test "leaves out reported posts by disabled authors, which show as deleted" do
    create :user, :system
    thread = create :forum_thread
    create(:forum_post, thread:)
    post = create :forum_post, thread:, user: create(:user, roles: [:staff])
    Moderation::ReportContent.(post, create(:user, roles: [:staff]), "Rude")
    post.user.update_column(:moderation_status, User.moderation_statuses[:disabled])

    assert_empty Forum::Thread::RetrievePostNumbersToCheck.(thread)
  end

  test "finds a flagged post by a disabled author" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    flagged = create :forum_post, thread:, moderation_status: :flagged, user: create(:user, moderation_status: :disabled)

    assert_equal [flagged.number], Forum::Thread::RetrievePostNumbersToCheck.(thread)
  end
end
