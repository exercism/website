class Mailshot
  class SendToAudienceSegment
    include Mandate

    queue_as :background

    initialize_with :mailshot, :audience_type, :audience_slug, :limit, :offset do
      @ar_relation, @user_extractor = mailshot.audience_for(audience_type, audience_slug)
    end

    # Required to stop potentially accidently hidden job-drops
    def guard_against_deserialization_errors? = false

    # TOOD: This is where we can add throttling to check how many
    # mails have been sent today and reschedule ourselves for the next
    # day if we've hit a limit
    def call
      send_to_segment!

      # If we had some records, schedule some more.
      # Once this is zero, we can safely finish the job.
      schedule_next_segment! if records.length.positive?
    rescue StandardError => e
      # I don't want this silently failing, but I do want it catching
      # and requeuing automatically by ActiveJob.
      Sentry.capture_exception(e)

      raise
    end

    private
    attr_reader :ar_relation, :user_extractor

    def send_to_segment!
      records.each do |record|
        user = user_extractor.(record)
        next unless user

        if mailshot.custom_mailer?
          User::Mailshot::SendWithCustomMailer.(user, mailshot)
        else
          User::Mailshot::Send.(user, mailshot)
        end
      end
    end

    def schedule_next_segment!
      Mailshot::SendToAudienceSegment.defer(
        mailshot, audience_type, audience_slug, limit, offset + limit,
        wait: 5.seconds
      )
    end

    # Each segment must page through the same order, or users will be skipped
    # or emailed twice. Without ORDER BY, Postgres gives no fixed order.
    memoize
    def records
      ar_relation.order(:id).offset(offset).limit(limit).to_a
    end
  end
end
