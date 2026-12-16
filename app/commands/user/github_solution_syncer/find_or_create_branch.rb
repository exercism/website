class User::GithubSolutionSyncer
  class FindOrCreateBranch
    include Mandate

    initialize_with :repo_full_name, :branch_name, :token

    def call
      # This will raise if the branch doesn't exit
      client.branch(repo_full_name, branch_name)
    rescue Octokit::NotFound
      # If it doesn't, then this is a naked repo, so create it.
      WithGitContext.() do |git|
        # No existing branch so create it
        git.("init", "-b", branch_name, "--object-format=#{object_format}")

        # Make sure we have the right user set
        git.("config", "user.name", User::GithubSolutionSyncer::BOT_NAME)
        git.("config", "user.email", User::GithubSolutionSyncer::BOT_EMAIL)

        # Make an empty commit and push it
        git.("commit", "--allow-empty", "-m", "Initial empty commit")
        git.("remote", "add", "origin", repo_url)
        git.("push", "origin", branch_name)
      end

      client.branch(repo_full_name, branch_name)
    end

    private
    def repo_url = "https://x-access-token:#{token}@github.com/#{repo_full_name}.git"
    def object_format = RetrieveObjectFormat.(repo_full_name, token)

    memoize
    def client = Octokit::Client.new(access_token: token)
  end
end
