class Submission::Representation::RerunForExercise
  include Mandate

  queue_as :background

  initialize_with :exercise

  def call
    # Newest first, so that a new representation starts with the latest last_submitted_at.
    submission_ids.sort.reverse.each_slice(BATCH_SIZE) do |ids|
      Submission::Representation::RerunBatch.defer(ids)
    end
  end

  private
  # There is no index on an exercise's submissions in id order, so reading the
  # ids in pages would sort all of them again for each page.
  def submission_ids
    Submission.where(track_id: exercise.track_id, exercise_id: exercise.id).joins(:iteration).pluck(:id)
  end

  BATCH_SIZE = 50
  private_constant :BATCH_SIZE
end
