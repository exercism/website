# Recaching takes longer the more solutions a representation has, so this keeps
# at most one recache waiting for each representation, however many submissions
# are moved to it or away from it.
class Exercise::Representation::ScheduleRecache
  include Mandate

  initialize_with :representation

  def call
    return unless claim!

    Exercise::Representation::Recache::InBackground.defer(representation, wait: WAIT)
  end

  def self.cache_key(representation) = "exercise_representation:#{representation.id}:recache_scheduled"

  private
  def claim!
    Rails.cache.write(self.class.cache_key(representation), true, unless_exist: true, expires_in: 1.day)
  end

  WAIT = 10.minutes
  private_constant :WAIT
end
