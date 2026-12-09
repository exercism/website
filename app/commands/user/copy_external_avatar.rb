# Copies a user's avatar from GitHub (or another host) into our own storage,
# in the background, when they sign up or sign in.
#
# If the download fails for a reason that may be temporary, Sidekiq retries
# the job with its usual backoff. Those failures are expected, so RetryLater
# is excluded from Sentry, and we only report the download error once the job
# has run out of retries (see the death handler in config/initializers/sidekiq.rb).
class User::CopyExternalAvatar
  include Mandate

  RetryLater = Class.new(StandardError)

  queue_as :default

  initialize_with :user, :url

  def self.report_retries_exhausted(exception)
    return unless exception.is_a?(RetryLater)

    Sentry.capture_exception(exception.cause || exception)
  end

  def call
    return if user.avatar.attached?
    return if url.blank?

    User::StoreExternalAvatar.(user, url, image)
  end

  private
  def image
    User::DownloadExternalAvatar.(url)
  rescue User::DownloadExternalAvatar::FailedError => e
    raise RetryLater, e.message
  end
end
