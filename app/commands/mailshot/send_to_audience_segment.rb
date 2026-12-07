class Mailshot
  # Mailshots used to page through their audience by offset, with this command.
  # A job queued before keyset paging was deployed still names this command
  # and an offset. This finds the last record those earlier batches sent to,
  # and carries on from there with Mailshot::SendToAudienceBatch.
  # Once no queued job names this command, it can be deleted.
  class SendToAudienceSegment
    include Mandate

    queue_as :background

    initialize_with :mailshot, :audience_type, :audience_slug, :limit, :offset

    # Required to stop potentially accidently hidden job-drops
    def guard_against_deserialization_errors? = false

    def call
      # If the audience has no more than `offset` records, they've all been sent to.
      return if after_id.nil?

      Mailshot::SendToAudienceBatch.(mailshot, audience_type, audience_slug, limit, after_id)
    end

    private
    # The earlier batches sent to the first `offset` records in id order,
    # so the next batch starts after the last of them.
    memoize
    def after_id
      return 0 if offset.zero?

      audience.order(:id).offset(offset - 1).pick(:id)
    end

    def audience = mailshot.audience_for(audience_type, audience_slug).first
  end
end
