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
  # The mentor role is left out, as anyone can become a mentor. The ghost user
  # can't go into purgatory, so it is trusted, and a report about its posts
  # becomes a review item.
  def trusted?
    user.moderation_exempt? || user.ghost? || user.moderation_approved? || trusted_role? ||
      enough_reputation?(TRUSTED_REPUTATION) ||
      num_forum_posts >= TRUSTED_FORUM_POSTS ||
      num_good_discussions_as_mentor >= TRUSTED_GOOD_DISCUSSIONS
  end

  private
  def maturing?
    user.insider? ||
      enough_reputation?(MATURING_REPUTATION) ||
      num_forum_posts >= MATURING_FORUM_POSTS ||
      num_good_discussions_as_mentor >= MATURING_GOOD_DISCUSSIONS ||
      enough_discussions_with_trusted_mentors?
  end

  # users.reputation includes publishing, so it can rule a user out without a query.
  # The reputation periods have no publishing category and are refreshed by a sweeper,
  # so the tokens are summed directly (an indexed lookup on user and category).
  def enough_reputation?(threshold)
    user.reputation >= threshold && non_publishing_reputation >= threshold
  end

  # Most users have fewer than three finished discussions, so the count rules them out
  # before we look at any mentor. Then we stop at the third discussion with a trusted mentor.
  def enough_discussions_with_trusted_mentors?
    return false if num_discussions_per_mentor.values.sum < MATURING_DISCUSSIONS_WITH_TRUSTED_MENTORS

    num_with_trusted_mentors = 0
    User.where(id: num_discussions_per_mentor.keys).find_each.any? do |mentor|
      num_with_trusted_mentors += num_discussions_per_mentor.fetch(mentor.id) if self.class.new(mentor).trusted?
      num_with_trusted_mentors >= MATURING_DISCUSSIONS_WITH_TRUSTED_MENTORS
    end
  end

  def trusted_role? = user.staff? || user.maintainer? || user.moderator? || user.supermentor?

  # The user's forum posts that are not deleted and that others can see, up to the trusted threshold.
  memoize
  def num_forum_posts
    Forum::Post.not_deleted.where(user_id: user.id, moderation_status: Moderatable::VISIBLE_STATUSES).
      limit(TRUSTED_FORUM_POSTS).count
  end

  memoize
  def non_publishing_reputation
    User::ReputationToken.where(user_id: user.id).where.not(category: :publishing).sum(:value)
  end

  # Counts up to the trusted threshold, so a mentor with thousands of discussions costs no more.
  memoize
  def num_good_discussions_as_mentor
    Mentor::Discussion.finished_normally.where(mentor_id: user.id, rating: %i[good great]).limit(TRUSTED_GOOD_DISCUSSIONS).count
  end

  memoize
  def num_discussions_per_mentor
    Mentor::Discussion.finished_normally.joins(:solution).where(solutions: { user_id: user.id }).group(:mentor_id).count
  end
end
