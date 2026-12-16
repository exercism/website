class User::GithubSolutionSyncer
  class SyncIteration
    include Mandate

    initialize_with :iteration

    def call
      return unless syncer&.enabled?

      files = FilesForIteration.(syncer, iteration)
      commit_message = GenerateCommitMessage.(syncer, iteration)

      if syncer.commit_to_main?
        CreateCommit.(syncer, files, commit_message, syncer.main_branch_name)
      else
        pr_title = GeneratePullRequestTitle.(syncer, "Iteration", iteration:)
        CreatePullRequest.(syncer, pr_title, pr_message) do |pr_branch_name, token|
          CreateCommit.(syncer, files, commit_message, pr_branch_name, token:)
        end
      end
    rescue GithubApp::InstallationNotFoundError
      # noop - installation may have been removed or GitHub may be having issues
    rescue Octokit::Forbidden
      # noop - the integration no longer has permission to access the repo
    rescue Octokit::ServerError
      requeue_job!(30.seconds)
    rescue RuntimeError
      # noop - git command may have failed due to transient issues or repo unavailability
    end

    private
    delegate :user, :exercise, :track, to: :iteration

    memoize
    def syncer = user.github_solution_syncer

    # The PR is written in English, and the job runs in the user's locale, where
    # ordinalize has no translation.
    def pr_message
      ordinal = I18n.with_locale(:en) { iteration.idx.ordinalize }
      desc = "This is a sync of %<handle>s's #{ordinal} iteration to the [#{exercise.title}](https://exercism.org/tracks/#{track.slug}/exercises/#{exercise.slug}) exercise on [Exercism's](https://exercism.org) [#{track.title} Track](https://exercism.org/tracks/#{track.slug})." # rubocop:disable Layout/LineLength
      GeneratePullRequestMessage.(user, desc)
    end
  end
end
