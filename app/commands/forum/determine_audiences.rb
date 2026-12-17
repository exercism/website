class Forum::DetermineAudiences
  include Mandate

  initialize_with :user

  def call
    return Forum::Category::AUDIENCES.dup if Forum.all_access?(user)

    [
      :everyone,
      (:bootcamp if bootcamp?),
      (:moderators if moderator?),
      (:maintainer_admins if user&.maintainer_admin?)
    ].compact
  end

  private
  def bootcamp? = user&.bootcamp_attendee? || user&.bootcamp_mentor? || moderator?
  def moderator? = Forum.moderator?(user)
end
