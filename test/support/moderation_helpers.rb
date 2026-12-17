# Builds the causes that Moderation::Flag and Moderation::CreateReviewItem take, and stubs Jev's API.
module ModerationHelpers
  JEV_SCORES = { spam: 0.0, abuse: 0.0, inappropriate: 0.0, offtopic: 0.0 }.freeze

  def jev_passed = Moderation::Result.passed(scores: JEV_SCORES)

  def jev_flagged(question = :spam) = Moderation::Result.flagged(question:, scores: JEV_SCORES.merge(question => 0.9))

  def report_cause(reporter: create(:user, roles: [:staff]), reason: "Rude") = Moderation::Report.new(reporter:, reason:)

  # Makes Jev's API answer with these scores, so no test calls the real API.
  def stub_jev_scores!(scores)
    answers = scores.transform_keys(&:to_s).transform_values { |score| { type: "noul", noul: score } }
    stub_request(:post, Exercism.config.jev_api_url).to_return(
      status: 200,
      headers: { "Content-Type" => "application/json" },
      body: { answers: }.to_json
    )
  end

  # Disables the user as a moderator does, which hides everything they have written.
  def disable_user!(user) = Moderation::UpdateUserStatus.(user, :disabled, create(:user, roles: [:moderator]))

  def maturing_user
    create(:user, roles: []).tap { |user| user.data.update!(insiders_status: :active) }.reload
  end
end
