# Works out how many times the normal rate limits a user gets. Trusted users get
# twice the normal limits, so that active community members aren't slowed down.
# Supermentors, moderators and maintainers (admins included) get five times.
#
# Rack::Attack asks for this on every API write, before the app has loaded the user,
# and working out trust can take several queries. So the answer is cached by user ID,
# and a change of trust or role takes up to CACHE_EXPIRY to apply.
class User::DetermineRateLimitMultiplier
  include Mandate

  NORMAL = 1
  TRUSTED = 2
  SUPER_TRUSTED = 5
  CACHE_EXPIRY = 10.minutes

  initialize_with :user_id

  def call
    return NORMAL if user_id.blank?

    Rails.cache.fetch("rate-limit-multiplier:#{user_id}", expires_in: CACHE_EXPIRY) { multiplier }
  end

  private
  def multiplier
    return NORMAL if user.nil? || user.disabled?
    return SUPER_TRUSTED if super_trusted?
    return TRUSTED if user.trusted?

    NORMAL
  end

  def super_trusted? = user.supermentor? || user.moderator? || user.maintainer?

  memoize
  def user = User.find_by(id: user_id)
end
