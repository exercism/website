# The website no longer syncs groups to the old Discourse forum, which is now
# read-only. Jobs queued before this release still name this command, so it
# stays for one release and does nothing. Delete it in the next release.
class User::SetDiscourseGroups
  include Mandate

  initialize_with :user

  def call; end
end
