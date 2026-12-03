# The answer from a Jev check. scores maps each question to a score from 0 to 1.
# flagged_question is the key of the first question over its threshold.
class Moderation::Result
  attr_reader :scores, :flagged_question

  def self.not_flagged(scores: {}) = new(scores:, flagged_question: nil)
  def self.flagged(question:, scores:) = new(scores:, flagged_question: question)

  def initialize(scores:, flagged_question:)
    @scores = scores
    @flagged_question = flagged_question
  end

  def flagged? = flagged_question.present?

  def reason
    return unless flagged?

    "Jev flagged this: #{Moderation::CheckWithJev::QUESTIONS.fetch(flagged_question)[:text]} (score #{scores.fetch(flagged_question)})"
  end
end
