# The goal of this job is to re-sync the organization members to guard
# against one of the GitHub webhook calls failing, which would result in
# members not being awarded reputation for their reviews
class SyncOrganizationMembersJob < ApplicationJob
  queue_as :dribble

  def perform = Github::OrganizationMember::SyncMembers.()
end
