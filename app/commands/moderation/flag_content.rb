# Moderation::Flag calls this when a record itself needs a moderator's decision.
class Moderation::FlagContent
  include Mandate

  initialize_with :record, :cause

  def call
    ActiveRecord::Base.transaction do
      Moderation::UpdateContentStatus.(record, :flagged, cause.reporter || User.system_user, reason: cause.reason)
      Moderation::CreateReviewItem.(record, record.moderation_author, cause)
    end
  end
end
