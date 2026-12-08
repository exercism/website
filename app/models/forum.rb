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

  # The text search configuration behind the forum's search. Its stemming makes
  # "loops" find "loop", and its stopword list leaves out only English filler
  # words, so the names of languages such as "go", "c", "r" and "d" are kept.
  SEARCH_CONFIG = "english".freeze
  SEARCH_QUERY_LENGTH = 200

  # The SQL that turns what someone typed into a search query, for the
  # search_vector columns.
  def self.search_query_sql(terms)
    ApplicationRecord.sanitize_sql_array(["websearch_to_tsquery('#{SEARCH_CONFIG}', ?)", terms.to_s.squish.first(SEARCH_QUERY_LENGTH)])
  end

  # The forum's moderators can see deleted content and staff-only categories,
  # edit and delete anyone's posts, post and edit in closed threads, and mark
  # any thread's resolution. This is access, so it comes from the moderator
  # role (see User::Roles), and is kept in this one place so that it is easy to
  # change.
  def self.moderator?(user) = !!user&.moderator?

  # The audiences of the categories the user can see (see
  # Forum::Category#audience). Everyone sees the categories for everyone. The
  # bootcamp's attendees and mentors see the Bootcamp category, as the
  # bootcamp_attendees and bootcamp_mentors groups did on Discourse (see
  # User::SetDiscourseGroups).
  def self.audiences(user)
    audiences = [:everyone]
    audiences << :bootcamp if user&.bootcamp_attendee? || user&.bootcamp_mentor?
    audiences
  end
end
