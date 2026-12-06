# Exercise::Representation::Recache#oldest_solution looks up the first published
# solution for a representation by id. This partial index lets Postgres read that
# row straight from the index, where before it walked solutions_pkey or sorted every
# matching row. It also serves the foreign key's ON DELETE SET NULL lookup, as does
# index_solutions_er_lookup, so the old single-column index is dropped. Both changes
# are made on production by hand, with the same names and definitions:
#
#   CREATE INDEX CONCURRENTLY index_solutions_er_oldest
#     ON solutions (published_exercise_representation_id, status, id)
#     WHERE published_exercise_representation_id IS NOT NULL;
#   DROP INDEX CONCURRENTLY index_solutions_on_published_exercise_representation_id;
class ReplaceSolutionsPublishedRepresentationIndex < ActiveRecord::Migration[7.2]
  disable_ddl_transaction!

  def up
    return if Rails.env.production?

    add_index :solutions, %i[published_exercise_representation_id status id],
      name: "index_solutions_er_oldest",
      where: "published_exercise_representation_id IS NOT NULL",
      algorithm: :concurrently, if_not_exists: true
    remove_index :solutions, name: "index_solutions_on_published_exercise_representation_id",
      algorithm: :concurrently, if_exists: true
  end

  def down
    return if Rails.env.production?

    add_index :solutions, :published_exercise_representation_id,
      name: "index_solutions_on_published_exercise_representation_id",
      algorithm: :concurrently, if_not_exists: true
    remove_index :solutions, name: "index_solutions_er_oldest",
      algorithm: :concurrently, if_exists: true
  end
end
