# Moves a published solution to another representation, and updates the cached
# columns of both without reading their other solutions. Recache works the same
# columns out from scratch, which takes longer the more solutions there are.
class Exercise::Representation::MovePublishedSolution
  include Mandate

  initialize_with :solution, :new_representation

  def call
    return if old_representation == new_representation

    ActiveRecord::Base.transaction do
      move_solution!

      # Always locking in the same order stops concurrent moves from deadlocking.
      [old_representation, new_representation].compact.sort_by(&:id).each do |representation|
        representation.with_lock { update_cache!(representation) }
      end
    end

    # The featured solutions of the old representation can have moved.
    Exercise::Representation::ScheduleRecache.(old_representation) if old_representation
    Exercise::Representation::ScheduleRecache.(new_representation)
  end

  private
  # Solution's callbacks queue a run of its tests, so this skips them.
  def move_solution! = solution.update_column(:published_exercise_representation_id, new_representation.id)

  def update_cache!(representation)
    return add_to!(representation) if representation == new_representation

    representation.update!(num_published_solutions: [representation.num_published_solutions - 1, 0].max)
  end

  def add_to!(representation)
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

  memoize
  def old_representation = solution.published_exercise_representation

  memoize
  def reputation
    UserTrack.where(track_id: new_representation.track_id, user_id: solution.user_id).pick(:reputation).to_i
  end
end
