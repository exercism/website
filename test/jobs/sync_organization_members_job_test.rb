require "test_helper"

class SyncOrganizationMembersJobTest < ActiveJob::TestCase
  test "syncs organization members" do
    Github::OrganizationMember::SyncMembers.expects(:call)

    SyncOrganizationMembersJob.perform_now
  end
end
