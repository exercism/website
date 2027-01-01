class Solution::UpdatePublishedExerciseRepresentation
  include Mandate

  # A rerun moves every published solution of an exercise, then recaches the
  # representations itself (see Submission::Representation::FinishRerun). It
  # mustn't trigger the solution's callbacks, which queue a test run.
  initialize_with :solution, rerun: false

  def call
    # This reads the solution again once it's locked, so it can't put back a
    # representation that a rerun has just moved the solution away from.
    solution.with_no_key_lock do
      # If they're the same, don't waste the cycles
      # This shouldn't really happen though
      next if old_representation == new_representation

      update_representation!
      @updated = true
    end

    recache!
  end

  private
  def update_representation!
    return solution.update_column(:published_exercise_representation_id, new_representation&.id) if rerun

    solution.update!(published_exercise_representation: new_representation)
  end

  def recache!
    return unless @updated
    return if rerun

    # This is commonly called within transactions, so give it 30secs to update
    Exercise::Representation::Recache.defer(old_representation, wait: 30.seconds) if old_representation
    Exercise::Representation::Recache.defer(new_representation, wait: 30.seconds) if new_representation
  end

  memoize
  def old_representation = solution.published_exercise_representation

  memoize
  def new_representation = solution.published_iterations.last&.submission&.exercise_representation
end
