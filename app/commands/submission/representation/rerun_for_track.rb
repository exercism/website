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
      # A chain that's already running for the exercise stops at its next chunk.
      chain_id = SecureRandom.compact_uuid
      Rails.cache.write(Submission::Representation::RerunBatch.chain_key(exercise), chain_id,
        expires_in: Submission::Representation::RerunBatch::CHAIN_EXPIRY)

      Submission::Representation::RerunBatch.defer(exercise, chain_id)
    end
  end
end
