require 'test_helper'

# Jobs queued before keyset paging was deployed still call this command with an offset.
class Mailshot::SendToAudienceSegmentTest < ActiveSupport::TestCase
  test "a queued job at an offset carries on after the users already sent to" do
    users = Array.new(5) { create :user, :admin }
    mailshot = create :mailshot

    sent = []
    User::Mailshot::Send.stubs(:call).with { |user, _| sent << user }

    assert_enqueued_with(
      job: MandateJob,
      args: ["Mailshot::SendToAudienceBatch", mailshot, :admins, nil, 2, users.fourth.id]
    ) do
      Mailshot::SendToAudienceSegment.(mailshot, :admins, nil, 2, 2)
    end
    assert_equal [users.third, users.fourth], sent

    perform_enqueued_jobs_until_empty
    assert_equal users.last(3), sent
  end

  test "a queued job at offset zero sends to everyone" do
    users = Array.new(3) { create :user, :admin }
    mailshot = create :mailshot

    sent = []
    User::Mailshot::Send.stubs(:call).with { |user, _| sent << user }

    Mailshot::SendToAudienceSegment.(mailshot, :admins, nil, 2, 0)
    perform_enqueued_jobs_until_empty

    assert_equal users, sent
  end

  test "a queued job past the end of the audience sends nothing and stops" do
    Array.new(2) { create :user, :admin }
    mailshot = create :mailshot

    User::Mailshot::Send.expects(:call).never

    assert_no_enqueued_jobs do
      Mailshot::SendToAudienceSegment.(mailshot, :admins, nil, 2, 4)
    end
  end

  test "a queued job for an audience from another table uses that table's ids" do
    users = Array.new(4) { create :user, :donor }
    mailshot = create :mailshot

    # Give the user_data rows ids in the opposite order to their users
    users.each_with_index do |user, idx|
      User::Data.where(id: user.data.id).update_all(id: 1_000_000 - idx)
    end

    sent = []
    User::Mailshot::Send.stubs(:call).with { |user, _| sent << user }

    Mailshot::SendToAudienceSegment.(mailshot, :donors, nil, 2, 2)
    perform_enqueued_jobs_until_empty

    assert_equal [users.second, users.first], sent
  end

  test "a job queued with the old arguments runs" do
    users = Array.new(3) { create :user, :admin }
    mailshot = create :mailshot

    sent = []
    User::Mailshot::Send.stubs(:call).with { |user, _| sent << user }

    MandateJob.perform_later("Mailshot::SendToAudienceSegment", mailshot, :admins, nil, 100, 1)
    perform_enqueued_jobs_until_empty

    assert_equal users.last(2), sent
  end
end
