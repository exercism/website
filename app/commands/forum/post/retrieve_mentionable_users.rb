class Forum::Post::RetrieveMentionableUsers
  include Mandate

  initialize_with :handles

  def call
    User.where(handle: handles.uniq).
      where.not(moderation_status: :disabled).
      where.not(id: User::GHOST_USER_ID)
  end
end
