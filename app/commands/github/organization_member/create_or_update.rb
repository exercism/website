class Github::OrganizationMember::CreateOrUpdate
  include Mandate

  initialize_with :username, attributes: Mandate::KWARGS

  def call
    ::Github::OrganizationMember.create!(username:).tap { award_reputation! }
  rescue ActiveRecord::RecordNotUnique
    ::Github::OrganizationMember.find_by!(username:).tap do |member|
      member.update!(attributes)
    end
  end

  private
  # Reviews only earn reputation for members, so award
  # any reviews that were made before they became one.
  def award_reputation!
    user = User.with_data.find_by(data: { github_username: username })
    return unless user

    User::ReputationToken::AwardForPullRequestsForUser.defer(user)
  end
end
