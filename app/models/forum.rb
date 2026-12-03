module Forum
  class ThreadClosedError < RuntimeError; end
  class PostNotInThreadError < RuntimeError; end
  class ThreadDeletedError < RuntimeError; end
  class PostDeletedError < RuntimeError; end
  class CategoryModeratorsOnlyError < RuntimeError; end

  def self.table_name_prefix = 'forum_'

  # A thread is "new" to a signed-in user for this long after it was created,
  # until they first read it.
  NEW_THREAD_PERIOD = 14.days

  # Anonymous thread views are counted once per IP address. The address is
  # hashed with this salt, so the raw IP is never stored.
  ANONYMOUS_VIEW_SALT = "forum-thread-anonymous-view-6f1c9a2e".freeze

  # The forum's moderators can see deleted content and staff-only categories,
  # edit and delete anyone's posts, post and edit in closed threads, and mark
  # any thread's resolution. This is access, so it comes from the moderator
  # role (see User::Roles), and is kept in this one place so that it is easy to
  # change.
  def self.moderator?(user) = !!user&.moderator?
end
