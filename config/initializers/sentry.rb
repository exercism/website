SENTRY_ACTIVE_STORAGE_FILTER = lambda do |event, hint|
  exception = hint[:exception]
  return event unless exception.is_a?(ActiveRecord::RecordNotFound)

  request_url = event.request&.url || ''
  return nil if request_url.include?('/rails/active_storage/')

  event
end

# Scripts run by hand with `bin/rails runner /tmp/script.rb` show their errors to
# whoever runs them. The app's own code never lives in /tmp.
SENTRY_ADHOC_SCRIPT_FILTER = lambda do |event, hint|
  backtrace = hint[:exception]&.backtrace || []
  return nil if backtrace.any? { |line| line.start_with?('/tmp/') }

  event
end

SENTRY_FILTERS = [SENTRY_ACTIVE_STORAGE_FILTER, SENTRY_ADHOC_SCRIPT_FILTER].freeze

if Rails.env.production?
  Sentry.init do |config|
    config.dsn = Exercism.config.sentry_rails_dsn
    config.environment = Rails.env
    config.breadcrumbs_logger = %i[active_support_logger http_logger]
    config.send_default_pii = false
    # BoundaryTooLongError comes from malformed multipart requests sent by scanners.
    config.excluded_exceptions += ['ActiveRecord::Deadlocked', 'MandateJob::PreqJobNotFinishedError',
                                   'Moderation::CheckWithJev::Unavailable', 'Rack::Multipart::BoundaryTooLongError',
                                   'User::CopyExternalAvatar::RetryLater']
    config.before_send = lambda do |event, hint|
      SENTRY_FILTERS.reduce(event) { |filtered, filter| filtered && filter.(filtered, hint) }
    end
  end
end
