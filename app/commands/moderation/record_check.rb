# We keep every Jev check so that we can set the thresholds from real scores.
# If Jev checked text that isn't saved yet, such as a mentor's first post, the check has no record.
class Moderation::RecordCheck
  include Mandate

  initialize_with :user, :result, record: nil

  def call
    ModerationCheck.create!(
      user:,
      record:,
      result_status: result.status,
      scores: result.scores,
      flagged_question: result.flagged_question&.to_s
    )
  end
end
