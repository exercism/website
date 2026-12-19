# Represents every iteration of a track again, so that solutions from before and
# after a representer change are grouped together. Run it from a console, for
# one track at a time. It is safe to run again.
class Submission::Representation::RerunForTrack
  include Mandate

  queue_as :background

  initialize_with :track

  def call
    track.exercises.find_each do |exercise|
      Submission::Representation::RerunForExercise.defer(exercise)
    end
  end
end
