class Submission::Representation::ProcessFailedRerun
  include Mandate

  initialize_with :submission, :git_sha, :result

  def call
    submission.with_no_key_lock do
      # The run was for a newer exercise version (see Rerun), or the submission
      # has moved to another version since.
      next unless git_sha == submission.git_sha
      next if submission.representation_generated?
      next if has_representation? && !submission.representation_queued?

      Submission::Representation::SetRerunStatus.(submission, has_representation? ? :generated : result)
    end
  end

  private
  def has_representation? = !!submission.submission_representation&.ops_success?
end
