class User::SetGithubUsername
  include Mandate

  initialize_with :user, :username

  def call
    return if user.github_username == username

    begin
      user.data.with_lock do
        user.data.update!(github_username: username)
      end

      User::ReputationToken::AwardForPullRequestsForUser.defer(user)
    rescue ActiveRecord::RecordNotUnique
      # Another account holds this username, for example because its owner
      # renamed on GitHub and someone else took the old name. We leave the
      # username unset. The failed update leaves the new value on the record,
      # so we put the old one back. Otherwise the user's next save (such as
      # Devise's remember_me) will autosave the data record and fail again.
      user.data.restore_attributes([:github_username])
    end
  end
end
