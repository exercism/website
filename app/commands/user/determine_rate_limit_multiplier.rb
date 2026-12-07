# Works out how many times the normal rate limits a user gets. Trusted users get
# twice the normal limits, so that active community members aren't slowed down.
# Supermentors, moderators and maintainers (admins included) get five times.
#
# Rack::Attack asks for this on every API write, before the app has loaded the user,
# and working out trust can take several queries. So the answer is cached by user ID,
# and a change of trust or role takes up to CACHE_EXPIRY to apply.
#
# Pass the user if it's already loaded, so that a cache miss doesn't load it again.
# Rack::Attack only knows the ID, so it passes user_id.
class User::DetermineRateLimitMultiplier
  include Mandate

  NORMAL = 1
  TRUSTED = 2
  SUPER_TRUSTED = 5
  CACHE_EXPIRY = 10.minutes

  # We might already have the user or not. We always need the user_id, but only want the user in some branches,
  # so we have some slightly awkward indirection here with this manual setting and found_user later.
  initialize_with user: nil, user_id: nil do
    @user_id ||= user&.id
  end

  def call
    return NORMAL if user_id.blank?

    Rails.cache.fetch("rate-limit-multiplier:#{user_id}", expires_in: CACHE_EXPIRY) { multiplier }
  end

  private
  def multiplier
    return NORMAL if found_user.nil? || found_user.disabled?
    return SUPER_TRUSTED if super_trusted?
    return TRUSTED if found_user.trusted?

    NORMAL
  end

  def super_trusted? = found_user.supermentor? || found_user.moderator? || found_user.maintainer?

  memoize
  def found_user = user || User.find_by(id: user_id)
end
