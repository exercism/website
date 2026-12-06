# The community solutions list sorts by the featured solution's number of lines
# and by its author's track reputation. These columns store both values on the
# representation, so the sorts need no joins. Exercise::Representation::Recache
# keeps them in step with prestigious_solution_id.
#
# This migration adds the columns and fills them for existing rows. The next
# migration creates the indexes. Production skips both, so run the same
# statements by hand there: the two ALTER statements, every batch of the UPDATE
# (from id 0 up to the largest id, in steps of BATCH_SIZE), then the indexes.
class AddRepresentationSortColumns < ActiveRecord::Migration[7.2]
  # Each batch commits on its own, so no single transaction holds locks for long.
  disable_ddl_transaction!

  BATCH_SIZE = 50_000

  def up
    return if Rails.env.production?

    add_column :exercise_representations, :prestigious_solution_num_loc, :integer, if_not_exists: true
    add_column :exercise_representations, :prestigious_solution_author_track_reputation, :integer, if_not_exists: true

    max_id = select_value("SELECT COALESCE(MAX(id), 0) FROM exercise_representations").to_i
    (0..max_id).step(BATCH_SIZE) { |low| execute backfill_sql(low, low + BATCH_SIZE) }
  end

  def down
    return if Rails.env.production?

    remove_column :exercise_representations, :prestigious_solution_author_track_reputation, if_exists: true
    remove_column :exercise_representations, :prestigious_solution_num_loc, if_exists: true
  end

  private
  # Copies the featured solution's num_loc and its author's reputation on the
  # exercise's track. A user with no user_tracks row counts as 0, as in
  # Exercise::Representation::Recache. The IS DISTINCT FROM check skips rows
  # that already hold the right values, so a re-run only touches what changed.
  def backfill_sql(low, high)
    <<~SQL
      UPDATE exercise_representations er
      SET prestigious_solution_num_loc = s.num_loc,
          prestigious_solution_author_track_reputation = COALESCE(ut.reputation, 0)
      FROM solutions s
      LEFT JOIN user_tracks ut
        ON ut.user_id = s.user_id
        AND ut.track_id = (SELECT e.track_id FROM exercises e WHERE e.id = s.exercise_id)
      WHERE s.id = er.prestigious_solution_id
        AND er.prestigious_solution_id IS NOT NULL
        AND er.id > #{low} AND er.id <= #{high}
        AND (er.prestigious_solution_num_loc IS DISTINCT FROM s.num_loc
          OR er.prestigious_solution_author_track_reputation IS DISTINCT FROM COALESCE(ut.reputation, 0))
    SQL
  end
end
