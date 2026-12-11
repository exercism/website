# The users with these handles who can be mentioned in a post.
class Forum::Post::RetrieveMentionableUsers
  include Mandate

  initialize_with :handles

  # users.handle is a citext column, which compares without case.
  def call
    User.where(handle: handles.uniq).
      where.not(moderation_status: :disabled).
      where.not(id: User::GHOST_USER_ID)
  end
end
