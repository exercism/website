# Represents every iteration of a track again, so that solutions from before and
# after a representer change are grouped together. Run it from a console, for
# one track at a time. It is safe to run again.
#
# Each exercise is rerun by its own chain of jobs, which run one at a time and
# work through its submissions in chunks (see RerunBatch). Once the chain has
# been through every submission, FinishRerun moves the exercise's published
# solutions and recaches its representations.
class Submission::Representation::RerunForTrack
  include Mandate

  queue_as :background

  initialize_with :track

  def call
    track.exercises.find_each do |exercise|
      Submission::Representation::RerunBatch.defer(exercise)
    end
  end
end
