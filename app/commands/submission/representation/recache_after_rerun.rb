# Recaches the next 200 of an exercise's representations after its rerun, then
# queues the next 200, until every representation has been recached. It goes
# newest first, so that the rerun's new groups fill up before the old ones are
# emptied.
class Submission::Representation::RecacheAfterRerun
  include Mandate
  include Submission::Representation::SkipsBrokenItems

  queue_as :background

  initialize_with :exercise, before_id: nil

  def call
    Exercise::Representation.where(id: representation_ids).includes(:exercise).order(id: :desc).each do |representation|
      skipping_if_broken(representation) do
        Exercise::Representation::Recache.(representation, count_submissions_now: true)
      end
    end

    queue_next_batch!
  end

  private
  def queue_next_batch!
    return if representation_ids.empty?

    self.class.defer(exercise, before_id: representation_ids.last)
  end

  # This reads all of the exercise's ids through its index, because a query
  # that starts from the last id would read other exercises' representations.
  memoize
  def representation_ids
    ids = Exercise::Representation.where(exercise_id: exercise.id).pluck(:id)
    ids = ids.select { |id| id < before_id } if before_id
    ids.sort.reverse.first(BATCH_SIZE)
  end

  BATCH_SIZE = 200
  private_constant :BATCH_SIZE
end
