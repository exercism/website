# A user's report on some content. Like a Jev result, it says why the content needs a moderator.
class Moderation::Report
  attr_reader :reporter, :reason

  def initialize(reporter:, reason:)
    @reporter = reporter
    @reason = reason
  end

  def source = :report
  def report? = true
  def flagged_question = nil
  def score = nil
end
