# Keeps a row for every check made with Jev, so we can see how it scores content.
class Moderation::RecordCheck
  include Mandate

  initialize_with :content, :result

  def call
    ModerationCheck.create!(
      content:,
      result_status: result.status,
      scores: result.scores,
      flagged_question: result.flagged_question&.to_s
    )
  end
end
