# Moderation::Flag calls this when a record itself needs a moderator's decision.
class Moderation::FlagContent
  include Mandate

  initialize_with :content, source: :system, reason: nil, reporter: nil, flagged_question: nil

  def call
    ActiveRecord::Base.transaction do
      Moderation::SetContentStatus.(content, :flagged, reporter || User.system_user, reason:)
      Moderation::CreateReviewItem.(content, content.moderation_author, source, reason:, reporter:, flagged_question:)
    end
  end
end
