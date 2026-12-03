# Builds the causes that Moderation::Flag and Moderation::CreateReviewItem take.
module ModerationHelpers
  JEV_SCORES = { spam: 0.0, abuse: 0.0, inappropriate: 0.0 }.freeze

  def jev_passed = Moderation::Result.passed(scores: JEV_SCORES)

  def jev_flagged(question = :spam) = Moderation::Result.flagged(question:, scores: JEV_SCORES.merge(question => 0.9))

  def report_cause(reporter: create(:user, roles: [:staff]), reason: "Rude") = Moderation::Report.new(reporter:, reason:)

  def maturing_user
    create(:user, roles: []).tap { |user| user.data.update!(insiders_status: :active) }.reload
  end
end
