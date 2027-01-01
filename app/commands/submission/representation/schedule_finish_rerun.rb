# A rerun's result can arrive after its exercise's chain has reached the end,
# for example from a track's own representer. This keeps at most one
# FinishRerun waiting for each exercise, however many results arrive. While the
# chain is still running, it holds the claim, so results schedule nothing.
class Submission::Representation::ScheduleFinishRerun
  include Mandate

  initialize_with :exercise

  def call
    return unless claim!

    Submission::Representation::FinishRerun.defer(exercise, wait: WAIT)
  end

  def self.cache_key(exercise) = "exercise:#{exercise.id}:finish_rerun_scheduled"

  private
  def claim!
    Rails.cache.write(self.class.cache_key(exercise), true, unless_exist: true, expires_in: 1.day)
  end

  WAIT = 10.minutes
  private_constant :WAIT
end
