class Conversation::DiscourseImport::UserMap < Forum::DiscourseImport::UserMap
  def [](discourse_user_id)
    return nil if discourse_user_id.nil?

    super
  end

  private
  def exercism_user_id(discourse_user_id, external_id, existing)
    return User::SYSTEM_USER_ID if discourse_user_id == Forum::DiscourseImport::DISCOURSE_SYSTEM_USER_ID

    external_id if existing.include?(external_id)
  end
end
