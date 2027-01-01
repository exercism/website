class Submission::Representation::ProcessFailedRerun
  include Mandate

  initialize_with :submission, :result

  def call
    return if submission.representation_generated?
    return if has_representation? && !submission.representation_queued?

    Submission::Representation::SetRerunStatus.(submission, has_representation? ? :generated : result)
  end

  private
  def has_representation? = submission.exercise_representation.present?
end
