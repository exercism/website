class Solution::UpdatePublishedExerciseRepresentation
  include Mandate

  initialize_with :solution

  def call
    # This reads the solution again once it's locked, so it can't put back a
    # representation that a rerun has just moved the solution away from.
    solution.with_no_key_lock do
      # If they're the same, don't waste the cycles
      # This shouldn't really happen though
      next if old_representation == new_representation

      solution.update!(published_exercise_representation: new_representation)
      @updated = true
    end

    recache!
  end

  private
  def recache!
    return unless @updated

    # This is commonly called within transactions, so give it 30secs to update
    Exercise::Representation::Recache.defer(old_representation, wait: 30.seconds) if old_representation
    Exercise::Representation::Recache.defer(new_representation, wait: 30.seconds) if new_representation
  end

  memoize
  def old_representation = solution.published_exercise_representation

  memoize
  def new_representation = solution.published_iterations.last&.submission&.exercise_representation
end
