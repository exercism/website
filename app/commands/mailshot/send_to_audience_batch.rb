class Mailshot
  class SendToAudienceBatch
    include Mandate

    queue_as :background

    initialize_with :mailshot, :audience_type, :audience_slug, :limit, :after_id do
      @ar_relation, @user_extractor = mailshot.audience_for(audience_type, audience_slug)
    end

    # Required to stop potentially accidently hidden job-drops
    def guard_against_deserialization_errors? = false

    # TOOD: This is where we can add throttling to check how many
    # mails have been sent today and reschedule ourselves for the next
    # day if we've hit a limit
    def call
      send_to_batch!
      schedule_next_batch!
    rescue StandardError => e
      # I don't want this silently failing, but I do want it catching
      # and requeuing automatically by ActiveJob.
      Sentry.capture_exception(e)

      raise
    end

    private
    attr_reader :ar_relation, :user_extractor

    def send_to_batch!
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

    # Once a batch comes back empty, every record has been sent to.
    def schedule_next_batch!
      return if records.empty?

      Mailshot::SendToAudienceBatch.defer(
        mailshot, audience_type, audience_slug, limit, records.last.id,
        wait: 5.seconds
      )
    end

    # Each batch starts after the last id of the batch before it. Some audiences
    # select from tables other than users (such as user_data), so the id is the
    # relation's own. Postgres can then start from that id in the primary key,
    # so a late batch of a big audience is as fast as the first one.
    #
    # Postgres doesn't carry users.id > after_id across the join to user_data,
    # so without the same condition on user_data.user_id, every batch of an
    # audience that joins user_data read user_data from the start.
    memoize
    def records
      relation = ar_relation.where(ar_relation.arel_table[:id].gt(after_id))
      relation = relation.where(User::Data.arel_table[:user_id].gt(after_id)) if joins_user_data?

      relation.order(:id).limit(limit).to_a
    end

    def joins_user_data? = ar_relation.model == User && ar_relation.joins_values.include?(:data)
  end
end
