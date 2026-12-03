# We keep every Jev check so that we can set the thresholds from real scores.
# If Jev flags a mentor's first post, no record exists, so the check has an author and no content.
class Moderation::RecordCheck
  include Mandate

  initialize_with :user, :result, content: nil

  def call
    ModerationCheck.create!(
      user:,
      content:,
      result_status: result.status,
      scores: result.scores,
      flagged_question: result.flagged_question&.to_s
    )
  end
end
