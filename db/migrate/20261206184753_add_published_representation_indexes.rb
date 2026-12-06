# These partial indexes serve the community solutions list, which only shows
# representations that have a published solution. They were created on production
# by hand, with CREATE INDEX CONCURRENTLY, using the same names and definitions:
#
#   CREATE INDEX CONCURRENTLY index_exercise_representations_published_popular
#     ON exercise_representations (exercise_id, num_published_solutions DESC, id)
#     WHERE num_published_solutions > 0;
#   CREATE INDEX CONCURRENTLY index_exercise_representations_published_prestigious
#     ON exercise_representations (exercise_id, prestigious_solution_id)
#     WHERE num_published_solutions > 0;
class AddPublishedRepresentationIndexes < ActiveRecord::Migration[7.2]
  disable_ddl_transaction!

  def up
    return if Rails.env.production?

    add_index :exercise_representations, %i[exercise_id num_published_solutions id],
      name: "index_exercise_representations_published_popular",
      order: { num_published_solutions: :desc },
      where: "num_published_solutions > 0",
      algorithm: :concurrently, if_not_exists: true
    add_index :exercise_representations, %i[exercise_id prestigious_solution_id],
      name: "index_exercise_representations_published_prestigious",
      where: "num_published_solutions > 0",
      algorithm: :concurrently, if_not_exists: true
  end

  def down
    return if Rails.env.production?

    remove_index :exercise_representations, name: "index_exercise_representations_published_prestigious",
      algorithm: :concurrently, if_exists: true
    remove_index :exercise_representations, name: "index_exercise_representations_published_popular",
      algorithm: :concurrently, if_exists: true
  end
end
