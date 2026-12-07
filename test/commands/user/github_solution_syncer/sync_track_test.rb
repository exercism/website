require "test_helper"

class User::GithubSolutionSyncer
  class SyncTrackTest < ActiveSupport::TestCase
    test "commits iterations in idx order" do
      user = create(:user)
      track = create(:track, slug: "ruby")
      exercise = create(:practice_exercise, track:, slug: "two-fer")
      solution = create(:practice_solution, user:, exercise:)
      syncer = create(:user_github_solution_syncer, user:)
      syncer.update!(processing_method: :commit)

      # Create the later iteration first, so idx order differs from id order
      iteration_2 = create(:iteration, solution:, submission: create(:submission, solution:), idx: 2)
      iteration_1 = create(:iteration, solution:, submission: create(:submission, solution:), idx: 1)

      FilesForIteration.stubs(:call).returns([{ path: "two_fer.rb", content: "code" }])
      GenerateCommitMessage.stubs(:call).with(anything, iteration_1).returns("Iteration 1")
      GenerateCommitMessage.stubs(:call).with(anything, iteration_2).returns("Iteration 2")

      repo = mock
      repo.stubs(:update).yields
      repo.stubs(:write_file)
      commits = sequence("commits")
      repo.expects(:commit_all).with("Iteration 1").in_sequence(commits)
      repo.expects(:commit_all).with("Iteration 2").in_sequence(commits)
      LocalGitRepo.stubs(:new).returns(repo)

      User::GithubSolutionSyncer::SyncTrack.(create(:user_track, user:, track:))
    end

    test "noops when installation token returns 404" do
      user = create(:user)
      track = create(:track, slug: "ruby")
      user_track = create(:user_track, user:, track:)
      create(:user_github_solution_syncer, user:)

      GithubApp.stubs(:generate_installation_token!).raises(GithubApp::InstallationNotFoundError)

      # Should not raise
      User::GithubSolutionSyncer::SyncTrack.(user_track)
    end

    test "noops when integration lacks permission" do
      user = create(:user)
      track = create(:track, slug: "ruby")
      user_track = create(:user_track, user:, track:)
      create(:user_github_solution_syncer, user:)

      CreatePullRequest.stubs(:call).raises(Octokit::Forbidden)

      # Should not raise
      User::GithubSolutionSyncer::SyncTrack.(user_track)
    end

    test "noops when git command fails" do
      user = create(:user)
      track = create(:track, slug: "ruby")
      user_track = create(:user_track, user:, track:)
      create(:user_github_solution_syncer, user:)

      CreatePullRequest.stubs(:call).raises(RuntimeError, "Command failed with exit 1: git")

      # Should not raise
      User::GithubSolutionSyncer::SyncTrack.(user_track)
    end

    test "requeues on server error" do
      user = create(:user)
      track = create(:track, slug: "ruby")
      user_track = create(:user_track, user:, track:)
      create(:user_github_solution_syncer, user:)

      CreatePullRequest.stubs(:call).raises(Octokit::ServerError)

      Mocha::Configuration.override(stubbing_non_existent_method: :allow) do
        cmd = User::GithubSolutionSyncer::SyncTrack.new(user_track)
        cmd.expects(:requeue_job!).with(30.seconds)
        cmd.()
      end
    end
  end
end
