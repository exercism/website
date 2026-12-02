# Works out how far Exercism trusts a user. Nothing is stored, so the answer
# always reflects the user's current activity.
class User::TrustLevel
  include Mandate

  TRUSTED_REPUTATION = 200
  MATURING_REPUTATION = 10
  TRUSTED_COUNT = 20
  MATURING_COUNT = 5

  initialize_with :user

  def call
    return :trusted if trusted?
    return :maturing if maturing?

    :untrusted
  end

  private
  # Roles are checked before the counts because they need no queries.
  # The mentor role is left out, as anyone can become a mentor.
  def trusted?
    user.moderation_approved? || trusted_role? ||
      enough_reputation?(TRUSTED_REPUTATION) ||
      num_forum_posts >= TRUSTED_COUNT ||
      num_finished_mentoring_sessions >= TRUSTED_COUNT
  end

  def trusted_role? = user.staff? || user.maintainer? || user.moderator? || user.supermentor?

  def maturing?
    user.insider? ||
      enough_reputation?(MATURING_REPUTATION) ||
      num_forum_posts >= MATURING_COUNT ||
      num_finished_mentoring_sessions >= MATURING_COUNT
  end

  # users.reputation includes publishing, so it can rule a user out without a query.
  # The reputation periods have no publishing category and are refreshed by a sweeper,
  # so the tokens are summed directly (an indexed lookup on user and category).
  def enough_reputation?(threshold)
    user.reputation >= threshold && non_publishing_reputation >= threshold
  end

  memoize
  def non_publishing_reputation
    User::ReputationToken.where(user_id: user.id).where.not(category: :publishing).sum(:value)
  end

  # Counts sessions where the user was the mentor.
  memoize
  def num_finished_mentoring_sessions
    user.track_mentorships.sum(:num_finished_discussions)
  end

  # The forum will fill this in.
  def num_forum_posts = 0
end
