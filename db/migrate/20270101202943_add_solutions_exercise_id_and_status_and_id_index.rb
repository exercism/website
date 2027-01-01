# Exercise::QueueSolutionHeadTestRuns reads an exercise's published solutions
# 1,000 at a time in id order. With this index, each batch starts from the last
# id of the batch before it, and reads only that exercise's published solutions.
#
# A partial index on (exercise_id, id) WHERE status = 3 would be smaller, but
# Rails sends the status as a bound parameter, and Postgres can't use a partial
# index for a generic plan of a prepared statement.
#
# It is created on production by hand, with the same name and definition:
#
#   CREATE INDEX CONCURRENTLY index_solutions_on_exercise_id_and_status_and_id
#     ON solutions (exercise_id, status, id);
class AddSolutionsExerciseIdAndStatusAndIdIndex < ActiveRecord::Migration[7.2]
  disable_ddl_transaction!

  def up
    return if Rails.env.production?

    add_index :solutions, %i[exercise_id status id], name: "index_solutions_on_exercise_id_and_status_and_id",
      algorithm: :concurrently, if_not_exists: true
  end

  def down
    return if Rails.env.production?

    remove_index :solutions, name: "index_solutions_on_exercise_id_and_status_and_id", algorithm: :concurrently, if_exists: true
  end
end
