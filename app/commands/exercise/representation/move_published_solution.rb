# Points a published solution at its submission's current representation, and
# updates the cached columns of the old and new representations without reading
# their other solutions. Recache works the same columns out from scratch, which
# takes longer the more solutions there are.
#
# The locks are always taken in the same order, so that concurrent moves can't
# deadlock: the solution, then the representations by id. The solution is read
# again once it's locked, so a repeated or concurrent move counts it once.
class Exercise::Representation::MovePublishedSolution
  include Mandate

  initialize_with :solution

  def call
    solution.with_no_key_lock do
      next unless needs_moving?

      lock_representations!
      remove_from_old_representation!
      add_to_new_representation!

      # Solution's callbacks queue a run of its tests, so this skips them.
      solution.update_column(:published_exercise_representation_id, new_representation.id)
      @moved = true
    end

    schedule_recaches!
  end

  private
  def needs_moving? = new_representation && new_representation != old_representation

  def lock_representations!
    @representations = Exercise::Representation.where(id: [old_representation&.id, new_representation.id]).
      order(:id).lock("FOR NO KEY UPDATE").index_by(&:id)
  end

  def remove_from_old_representation!
    return unless old_representation

    locked(old_representation).then do |representation|
      representation.update!(num_published_solutions: [representation.num_published_solutions - 1, 0].max)
    end
  end

  def add_to_new_representation!
    representation = locked(new_representation)
    representation.num_published_solutions += 1
    feature_solution!(representation) unless solution.user_id == User::GHOST_USER_ID
    representation.save!
  end

  def feature_solution!(representation)
    if representation.oldest_solution_id.nil? || solution.id < representation.oldest_solution_id
      representation.oldest_solution = solution
    end

    # With no reputation on either side, the oldest solution is featured.
    top_reputation = representation.prestigious_solution_author_track_reputation.to_i
    return if reputation < top_reputation || (reputation == top_reputation && representation.oldest_solution != solution)

    representation.prestigious_solution = solution
    representation.prestigious_solution_num_loc = solution.num_loc
    representation.prestigious_solution_author_track_reputation = reputation
  end

  # The old representation's featured solutions can have moved.
  def schedule_recaches!
    return unless @moved

    @representations.each_value { |representation| Exercise::Representation::ScheduleRecache.(representation) }
  end

  def locked(representation) = @representations.fetch(representation.id)

  memoize
  def old_representation = solution.published_exercise_representation

  memoize
  def new_representation = solution.published_iterations.last&.submission&.exercise_representation

  memoize
  def reputation
    UserTrack.where(track_id: new_representation.track_id, user_id: solution.user_id).pick(:reputation).to_i
  end
end
