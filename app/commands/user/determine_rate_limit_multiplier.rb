# Trusted users get higher rate limits, so that active community members aren't slowed down.
# Working out trust can take several queries, and Rack::Attack asks on every API write,
# so we cache the answer. A change of trust or role can take up to CACHE_EXPIRY to apply.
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
