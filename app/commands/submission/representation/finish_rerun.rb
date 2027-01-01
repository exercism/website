# Once an exercise's submissions have been rerun, this moves its published
# solutions to their new representations and recaches every representation of
# the exercise. It works out everything from what's stored when it runs, in a
# few statements over the whole exercise, so it never loads solutions one by one
# and it's safe to run again at any time.
#
# Students can submit and publish while this runs. Solutions are moved in
# batches, and each batch locks its solutions before it works out where they
# belong. Solution::UpdatePublishedExerciseRepresentation takes the same lock,
# so whichever runs second works from what the other stored. If a
# representation is recached by someone else after the recache has read it, the
# recache leaves it alone, and runs again to work from what was stored.
class Submission::Representation::FinishRerun
  include Mandate

  queue_as :background

  initialize_with :exercise

  def call
    # This has to come first, so that a result that arrives during this run schedules another one.
    Rails.cache.delete(Submission::Representation::ScheduleFinishRerun.cache_key(exercise))

    with_exercise_lock do
      move_published_solutions!
      recache_representations!
    end
  rescue StandardError => e
    Sentry.capture_exception(e)

    raise
  end

  StillChanging = Class.new(StandardError)

  private
  # Only one of these runs for an exercise at a time.
  def with_exercise_lock
    connection.execute(sanitize("SELECT pg_advisory_lock(hashtext('finish_rerun'), :exercise_id)"))
    yield
  ensure
    connection.execute(sanitize("SELECT pg_advisory_unlock(hashtext('finish_rerun'), :exercise_id)"))
  end

  def move_published_solutions!
    published_solution_ids.each_slice(MOVE_BATCH_SIZE) { |ids| move_batch!(ids) }
  end

  def move_batch!(ids)
    ActiveRecord::Base.transaction do
      locked_ids = connection.exec_query(sanitize(LOCK_SOLUTIONS, ids:)).rows.flatten
      connection.exec_query(sanitize(MOVE_PUBLISHED_SOLUTIONS, ids: locked_ids)) if locked_ids.any?
    end
  end

  # The index on the exercise and status has the ids, so this doesn't read
  # other exercises' solutions.
  def published_solution_ids
    connection.exec_query(sanitize(PUBLISHED_SOLUTION_IDS)).rows.flatten
  end

  # The statement returns the number of rows it meant to change and the number
  # it changed. They differ if someone recached one of the rows in between.
  def recache_representations!
    MAX_PASSES.times do
      num_changes, num_updated = connection.exec_query(sanitize(RECACHE_REPRESENTATIONS)).rows.first
      return if num_changes == num_updated
    end

    raise StillChanging, "Exercise #{exercise.id} kept changing while its rerun finished"
  end

  def sanitize(sql, **extra) = ActiveRecord::Base.sanitize_sql_array([sql, params.merge(extra)])
  def connection = ActiveRecord::Base.connection

  memoize
  def params
    {
      exercise_id: exercise.id,
      track_id: exercise.track_id,
      hello_world: exercise.slug == "hello-world",
      published: Solution.statuses[:published],
      passed: Submission.tests_statuses[:passed],
      ghost_user_id: User::GHOST_USER_ID
    }
  end

  MAX_PASSES = 5
  MOVE_BATCH_SIZE = 1000

  PUBLISHED_SOLUTION_IDS = <<~SQL.freeze
    SELECT id
    FROM solutions
    WHERE exercise_id = :exercise_id AND status = :published
    ORDER BY id
  SQL

  LOCK_SOLUTIONS = <<~SQL.freeze
    SELECT id
    FROM solutions
    WHERE id IN (:ids) AND published_at IS NOT NULL
    ORDER BY id
    FOR NO KEY UPDATE
  SQL

  # A published solution belongs with the representation of its latest published
  # iteration, as Solution#published_iterations and Submission#exercise_representation
  # work it out. A solution with no representation to move to stays where it is.
  MOVE_PUBLISHED_SOLUTIONS = <<~SQL.freeze
    UPDATE solutions
    SET published_exercise_representation_id = representation.id
    FROM solutions locked
    CROSS JOIN LATERAL (
      SELECT iterations.submission_id
      FROM iterations
      WHERE iterations.solution_id = locked.id AND iterations.deleted_at IS NULL
      ORDER BY iterations.id = locked.published_iteration_id DESC, iterations.idx DESC, iterations.id DESC
      LIMIT 1
    ) iteration
    CROSS JOIN LATERAL (
      SELECT exercise_representations.id
      FROM submissions
      JOIN submission_representations
        ON submission_representations.submission_id = submissions.id
        AND submission_representations.exercise_representer_version = submissions.exercise_representer_version
      JOIN exercise_representations
        ON exercise_representations.exercise_id_and_ast_digest_idx_cache = submission_representations.exercise_id_and_ast_digest_idx_cache
      WHERE submissions.id = iteration.submission_id
      ORDER BY submission_representations.id DESC,
        exercise_representations.exercise_version DESC,
        exercise_representations.id DESC
      LIMIT 1
    ) representation
    WHERE locked.id IN (:ids)
      AND solutions.id = locked.id
      AND solutions.published_exercise_representation_id IS DISTINCT FROM representation.id
  SQL
  private_constant :MAX_PASSES, :MOVE_BATCH_SIZE, :PUBLISHED_SOLUTION_IDS, :LOCK_SOLUTIONS, :MOVE_PUBLISHED_SOLUTIONS

  # Works out the same columns as Exercise::Representation::Recache and
  # UpdateNumSubmissions. Of the authors with the same reputation, the one with
  # the oldest solution is featured.
  RECACHE_REPRESENTATIONS = <<~SQL.freeze
    WITH representations AS MATERIALIZED (
      SELECT id, exercise_id_and_ast_digest_idx_cache AS digest_key,
        num_published_solutions, oldest_solution_id, prestigious_solution_id,
        prestigious_solution_num_loc, prestigious_solution_author_track_reputation, num_submissions
      FROM exercise_representations
      WHERE exercise_id = :exercise_id
    ),
    published AS MATERIALIZED (
      SELECT id, user_id, num_loc, published_exercise_representation_id AS representation_id
      FROM solutions
      WHERE exercise_id = :exercise_id AND status = :published AND published_exercise_representation_id IS NOT NULL
    ),
    reputations AS MATERIALIZED (
      SELECT user_id, reputation
      FROM user_tracks
      WHERE track_id = :track_id AND reputation > 0 AND user_id IN (SELECT user_id FROM published)
    ),
    counts AS (
      SELECT representation_id,
        COUNT(*) AS num_published_solutions,
        MIN(id) FILTER (WHERE user_id <> :ghost_user_id) AS oldest_solution_id
      FROM published
      GROUP BY representation_id
    ),
    prestigious AS (
      SELECT DISTINCT ON (published.representation_id)
        published.representation_id, published.id, published.num_loc, reputations.reputation
      FROM published
      JOIN reputations ON reputations.user_id = published.user_id
      ORDER BY published.representation_id, reputations.reputation DESC, published.id
    ),
    links AS (
      SELECT exercise_id_and_ast_digest_idx_cache AS digest_key, COUNT(DISTINCT submission_id) AS num_submissions
      FROM submission_representations
      WHERE exercise_id_and_ast_digest_idx_cache IN (SELECT digest_key FROM representations)
      GROUP BY exercise_id_and_ast_digest_idx_cache
    ),
    computed AS (
      SELECT representations.*,
        COALESCE(counts.num_published_solutions, 0) AS new_num_published_solutions,
        counts.oldest_solution_id AS new_oldest_solution_id,
        COALESCE(prestigious.id, oldest.id) AS new_prestigious_solution_id,
        CASE WHEN prestigious.id IS NOT NULL THEN prestigious.num_loc ELSE oldest.num_loc END AS new_prestigious_solution_num_loc,
        CASE WHEN prestigious.id IS NOT NULL THEN prestigious.reputation WHEN oldest.id IS NOT NULL THEN 0 END
          AS new_prestigious_solution_author_track_reputation,
        CASE
          WHEN :hello_world THEN 0
          WHEN representations.num_submissions > 0 OR EXISTS (
            SELECT 1
            FROM submission_representations
            JOIN submissions ON submissions.id = submission_representations.submission_id
            WHERE submission_representations.exercise_id_and_ast_digest_idx_cache = representations.digest_key
              AND submissions.tests_status = :passed
          ) THEN COALESCE(links.num_submissions, 0)
          ELSE 0
        END AS new_num_submissions
      FROM representations
      LEFT JOIN counts ON counts.representation_id = representations.id
      LEFT JOIN published oldest ON oldest.id = counts.oldest_solution_id
      LEFT JOIN prestigious ON prestigious.representation_id = representations.id
      LEFT JOIN links ON links.digest_key = representations.digest_key
    ),
    changes AS MATERIALIZED (
      SELECT *
      FROM computed
      WHERE (num_published_solutions, oldest_solution_id, prestigious_solution_id,
          prestigious_solution_num_loc, prestigious_solution_author_track_reputation, num_submissions)
        IS DISTINCT FROM (new_num_published_solutions, new_oldest_solution_id, new_prestigious_solution_id,
          new_prestigious_solution_num_loc, new_prestigious_solution_author_track_reputation, new_num_submissions)
    ),
    updated AS (
      UPDATE exercise_representations
      SET num_published_solutions = changes.new_num_published_solutions,
        oldest_solution_id = changes.new_oldest_solution_id,
        prestigious_solution_id = changes.new_prestigious_solution_id,
        prestigious_solution_num_loc = changes.new_prestigious_solution_num_loc,
        prestigious_solution_author_track_reputation = changes.new_prestigious_solution_author_track_reputation,
        num_submissions = changes.new_num_submissions,
        updated_at = NOW() AT TIME ZONE 'UTC'
      FROM changes
      WHERE exercise_representations.id = changes.id
        AND (exercise_representations.num_published_solutions, exercise_representations.oldest_solution_id,
            exercise_representations.prestigious_solution_id, exercise_representations.prestigious_solution_num_loc,
            exercise_representations.prestigious_solution_author_track_reputation, exercise_representations.num_submissions)
          IS NOT DISTINCT FROM (changes.num_published_solutions, changes.oldest_solution_id,
            changes.prestigious_solution_id, changes.prestigious_solution_num_loc,
            changes.prestigious_solution_author_track_reputation, changes.num_submissions)
      RETURNING 1
    )
    SELECT (SELECT COUNT(*) FROM changes), (SELECT COUNT(*) FROM updated)
  SQL
  private_constant :RECACHE_REPRESENTATIONS
end
