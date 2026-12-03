# Works out how far Exercism trusts a user. Nothing is stored, so the answer
# always reflects the user's current activity.
class Moderation::TrustLevel
  include Mandate

  TRUSTED_REPUTATION = 200
  MATURING_REPUTATION = 10
  TRUSTED_FORUM_POSTS = 20
  MATURING_FORUM_POSTS = 10
  TRUSTED_GOOD_DISCUSSIONS = 20
  MATURING_GOOD_DISCUSSIONS = 3
  MATURING_DISCUSSIONS_WITH_TRUSTED_MENTORS = 3

  initialize_with :user

  def call
    return :trusted if trusted?
    return :maturing if maturing?

    :untrusted
  end

  # Public so that the check on a student's mentors does not work out their
  # full level, which would send it round in circles.
  # Roles and counts are checked in order of cost, cheapest first.
  # The mentor role is left out, as anyone can become a mentor.
  def trusted?
    user.moderation_approved? || trusted_role? ||
      enough_reputation?(TRUSTED_REPUTATION) ||
      num_forum_posts >= TRUSTED_FORUM_POSTS ||
      num_good_discussions_as_mentor(TRUSTED_GOOD_DISCUSSIONS) >= TRUSTED_GOOD_DISCUSSIONS
  end

  private
  def maturing?
    user.insider? ||
      enough_reputation?(MATURING_REPUTATION) ||
      num_forum_posts >= MATURING_FORUM_POSTS ||
      num_good_discussions_as_mentor(MATURING_GOOD_DISCUSSIONS) >= MATURING_GOOD_DISCUSSIONS ||
      enough_discussions_with_trusted_mentors?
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

  # Counts up to the limit, so a mentor with thousands of discussions costs no more.
  def num_good_discussions_as_mentor(limit)
    Mentor::Discussion.finished_normally.where(mentor_id: user.id, rating: %i[good great]).limit(limit).count
  end

  # Stops at the third discussion with a trusted mentor.
  def enough_discussions_with_trusted_mentors?
    trusted_mentor_discussions = discussions_as_student.lazy.select { |discussion| self.class.new(discussion.mentor).trusted? }
    trusted_mentor_discussions.first(MATURING_DISCUSSIONS_WITH_TRUSTED_MENTORS).size >= MATURING_DISCUSSIONS_WITH_TRUSTED_MENTORS
  end

  def discussions_as_student
    Mentor::Discussion.finished_normally.joins(:solution).where(solutions: { user_id: user.id }).includes(:mentor)
  end

  def trusted_role? = user.staff? || user.maintainer? || user.moderator? || user.supermentor?
  # The forum is not on main yet. Once it is, this counts the user's posts
  # that are not deleted and whose moderation status is none or approved.
  def num_forum_posts = 0
end
