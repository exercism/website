# Moves the next 500 of an exercise's published solutions to their new
# representations after its rerun, then queues the next 500. Once there are
# none left, RecacheAfterRerun takes over.
class Submission::Representation::FinishRerun
  include Mandate
  include Submission::Representation::SkipsBrokenItems

  queue_as :background

  initialize_with :exercise, after_id: 0

  def call
    Solution.where(id: solution_ids).order(:id).each do |solution|
      skipping_if_broken(solution) { Solution::UpdatePublishedExerciseRepresentation.(solution, rerun: true) }
    end

    queue_next_step!
  end

  private
  def queue_next_step!
    return Submission::Representation::RecacheAfterRerun.defer(exercise) if solution_ids.empty?

    self.class.defer(exercise, after_id: solution_ids.last)
  end

  # This reads all of the exercise's ids through its index, because a query
  # that starts from the last id would read other exercises' solutions.
  memoize
  def solution_ids
    Solution.where(exercise_id: exercise.id, status: :published).pluck(:id).
      select { |id| id > after_id }.sort.first(BATCH_SIZE)
  end

  BATCH_SIZE = 500
  private_constant :BATCH_SIZE
end
