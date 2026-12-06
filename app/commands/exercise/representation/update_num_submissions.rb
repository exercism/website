class Exercise::Representation::UpdateNumSubmissions
  include Mandate

  queue_as :solution_processing

  initialize_with :representation

  def call
    representation.update!(num_submissions:)
  end

  private
  # We count every submission with this representation, whatever its test
  # result. Submissions with the same representation almost always share a
  # result, and filtering on tests_status means reading one submissions row
  # per match, which takes many seconds for popular representations.
  #
  # A representation only counts once one of its submissions has passed.
  # If num_submissions is already above 0, we've seen a pass before, so we
  # skip that check and just recount.
  def num_submissions
    # It's very computationally expensive to work this out
    # for hello world where there are generally hundreds of
    # thousands of identical solutions. So we just ignore this.
    return 0 if representation.exercise.slug == "hello-world"
    return 0 unless any_submission_passed?

    representation.submission_representations.distinct.count(:submission_id)
  end

  def any_submission_passed?
    return true if representation.num_submissions.positive?

    representation.submission_representations.joins(:submission).
      where(submissions: { tests_status: :passed }).
      exists?
  end
end
