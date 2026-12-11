class User::AcquiredBadge::Create
  include Mandate

  # With notify: false, the badge arrives already revealed, with no
  # notification and no email.
  initialize_with :user, :slug, send_email: true, notify: true

  def call
    # Check to see if it exists already before
    # doing any other expensive things
    acquired_badge = User::AcquiredBadge.find_by(user:, badge:)
    return acquired_badge if acquired_badge

    # Check if the badge should be awarded.
    # Raise an exception if not
    raise BadgeCriteriaNotFulfilledError unless badge.award_to?(user)

    # Build the badge
    begin
      User::AcquiredBadge.create!(
        user:,
        badge:,
        revealed: !notify
      ).tap { |uab| notify!(uab) if notify }

    # Guard against the race condition
    # and return the badge if it's been created
    # in parallel to this command
    rescue ActiveRecord::RecordNotUnique
      User::AcquiredBadge.find_by!(
        user:,
        badge:
      )
    end
  end

  private
  def notify!(uab)
    if badge.send_email_on_acquisition? && send_email
      User::Notification::CreateEmailOnly.(user, :acquired_badge,
        user_acquired_badge: uab)
    end

    User::Notification::Create.(user, badge.notification_key) if badge.notification_key.present?
    User::ResetCache.defer(user, :has_unrevealed_badges?)
  end

  memoize
  def badge
    Badge.find_by_slug!(slug) # rubocop:disable Rails/DynamicFindBy
  end
end
