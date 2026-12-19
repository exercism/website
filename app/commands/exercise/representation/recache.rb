class Exercise::Representation::Recache
  include Mandate

  queue_as :solution_processing

  initialize_with :representation, last_submitted_at: nil, force: false

  # rubocop:disable Style/IfUnlessModifier
  # rubocop:disable Style/GuardClause
  def call
    update_model!

    # If the representation has changed, or we're actively specifying a new
    # last_submitted_at (even if it's the same as previous), then we should
    # recaculate num submissions to be safae.
    if representation_changed? || last_submitted_at || force
      Exercise::Representation::UpdateNumSubmissions.defer(representation)
    end
  end
  # rubocop:enable Style/IfUnlessModifier
  # rubocop:enable Style/GuardClause

  # Keeps the recaches from a rerun of a whole track off the queue that new
  # submissions use. Queue it with ScheduleRecache.
  class InBackground < self
    queue_as :background

    def call
      # This has to come first, so that a change made during the recache schedules another one.
      Rails.cache.delete(Exercise::Representation::ScheduleRecache.cache_key(representation))

      # The lock stops this overwriting the count while MovePublishedSolution changes it.
      representation.with_no_key_lock { update_model! }
      Exercise::Representation::UpdateNumSubmissions.(representation)
    end
  end

  private
  delegate :exercise, to: :representation

  def update_model!
    prestigious_solution, author_track_reputation = prestigious_solution_and_reputation

    # The two prestigious_solution_* columns are copies of the featured
    # solution's num_loc and its author's track reputation. They let the
    # community solutions list sort without joining solutions or users.
    attrs = {
      oldest_solution:,
      prestigious_solution:,
      prestigious_solution_num_loc: prestigious_solution&.num_loc,
      prestigious_solution_author_track_reputation: prestigious_solution && author_track_reputation,
      num_published_solutions: representation.published_solutions.count
    }

    attrs[:last_submitted_at] = last_submitted_at if last_submitted_at
    representation.update!(attrs)
  end

  # Memoized because prestigious_solution_and_reputation falls back to it,
  # so update_model! would otherwise run the same query twice.
  memoize
  def oldest_solution
    representation.published_solutions.
      where.not(user_id: User::GHOST_USER_ID).
      first
  end

  # Picks the published solver with the highest reputation on this track,
  # falling back to the oldest solution when nobody has any.
  #
  # This *must* stay rank-then-fetch: rank on user_ids only, then fetch the
  # single winning solution. Ranking is served entirely from indexes - the
  # subquery by index_solutions_er_lookup, the ordering by
  # index_user_tracks_track_reputation_user - and never touches a solutions
  # or user_tracks row. That matters a lot: user_tracks rows average ~28KB
  # (86GB across 3.09M rows, thanks to the summary_data/objectives blobs),
  # so any plan that fetches them pays ~0.75ms per row cold.
  #
  # Selecting solution columns during the ranking is similarly fatal: it
  # turns a 36ms covering index read of 64,077 rows into 58,728 random row
  # fetches. Measured on representation 942044 (track 16, 64,077 published
  # solvers), the naive `SELECT solutions.* ... LEFT JOIN user_tracks
  # ORDER BY COALESCE(reputation, 0)` took 108,000ms against this shape's
  # 81ms.
  #
  # Returns the solution and its author's reputation on this track. The
  # reputation comes from the same index-only read that does the ranking, so
  # it costs no extra query. When we fall back to the oldest solution, nobody
  # has reputation above zero, so the reputation is 0.
  def prestigious_solution_and_reputation
    user_id, reputation = UserTrack.
      where(track_id: exercise.track_id).
      # This condition is load-bearing for *performance*, not just for the
      # oldest_solution fallback below. Without it the optimiser abandons
      # index_user_tracks_track_reputation_user and the query goes from
      # 81ms to 2,432ms. Do not remove it as redundant.
      where('user_tracks.reputation > 0').
      where(user_id: representation.published_solutions.select(:user_id)).
      order(reputation: :desc).
      pick(:user_id, :reputation)

    return [oldest_solution, 0] unless user_id

    [representation.published_solutions.find_by!(user_id:), reputation]
  end

  memoize
  def representation_changed?
    representation.previous_changes.present?
  end
end
