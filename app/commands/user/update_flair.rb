# A user shows one flair, beside their handle and on their profile.
# If they qualify for several, the first one below wins. Roles come
# before Insiders, as nearly every role holder is also an Insider.
class User::UpdateFlair
  include Mandate

  queue_as :default

  initialize_with :user

  def call = user.update!(flair:)

  private
  memoize
  def flair
    return :founder if user.founder?
    return :staff if user.staff?
    return :maintainer if user.maintainer?
    return :moderator if user.moderator?
    return :supermentor if user.supermentor?
    return :lifetime_insider if user.insiders_status_active_lifetime?
    return :insider if user.insiders_status_active?

    nil
  end
end
