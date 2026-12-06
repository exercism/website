# These partial indexes serve the fewest-lines and highest-reputation sorts of
# the community solutions list. Production skips this migration, so run the
# same statements by hand there, after the backfill in
# AddRepresentationSortColumns:
#
#   CREATE INDEX CONCURRENTLY index_exercise_representations_published_fewest_loc
#     ON exercise_representations (exercise_id, prestigious_solution_num_loc, id)
#     WHERE num_published_solutions > 0;
#   CREATE INDEX CONCURRENTLY index_exercise_representations_published_reputation
#     ON exercise_representations (exercise_id, prestigious_solution_author_track_reputation DESC NULLS LAST, id)
#     WHERE num_published_solutions > 0;
class AddRepresentationSortIndexes < ActiveRecord::Migration[7.2]
  disable_ddl_transaction!

  def up
    return if Rails.env.production?

    add_index :exercise_representations, %i[exercise_id prestigious_solution_num_loc id],
      name: "index_exercise_representations_published_fewest_loc",
      where: "num_published_solutions > 0",
      algorithm: :concurrently, if_not_exists: true
    add_index :exercise_representations, %i[exercise_id prestigious_solution_author_track_reputation id],
      name: "index_exercise_representations_published_reputation",
      order: { prestigious_solution_author_track_reputation: "DESC NULLS LAST" },
      where: "num_published_solutions > 0",
      algorithm: :concurrently, if_not_exists: true
  end

  def down
    return if Rails.env.production?

    remove_index :exercise_representations, name: "index_exercise_representations_published_reputation",
      algorithm: :concurrently, if_exists: true
    remove_index :exercise_representations, name: "index_exercise_representations_published_fewest_loc",
      algorithm: :concurrently, if_exists: true
  end
end
