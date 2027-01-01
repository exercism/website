# Represents every iteration of a track again with Rosetta, so that solutions
# from before and after a change to its representations are grouped together.
# Run it from a console, for one track at a time, and don't run it for a track
# whose rerun is still going. Running it again once it has finished changes
# nothing.
#
# Each exercise is rerun by its own chain of jobs, one job at a time: RerunBatch
# for its submissions, then FinishRerun for its published solutions, then
# RecacheAfterRerun for its representations. That way only one job writes to an
# exercise's representations at a time.
class Submission::Representation::RerunForTrack
  include Mandate

  queue_as :background

  initialize_with :track

  def call
    raise "#{track.slug} doesn't get its representations from Rosetta" unless track.rosetta_representations?

    track.exercises.find_each do |exercise|
      Submission::Representation::RerunBatch.defer(exercise)
    end
  end
end
