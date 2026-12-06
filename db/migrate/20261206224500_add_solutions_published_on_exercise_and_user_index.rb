# The community solutions username search finds the matching users' published
# solutions to one exercise. With this index, those lookups read only that
# exercise's published solutions, from the index alone. Through index_solutions_on_user_id_and_exercise_id,
# each lookup was a separate disk read, and a common prefix took 4.5s cold.
# It is created on production by hand, with the same name and definition:
#
#   CREATE INDEX CONCURRENTLY index_solutions_published_on_exercise_and_user
#     ON solutions (exercise_id, user_id) INCLUDE (id, published_exercise_representation_id)
#     WHERE status = 3 AND published_exercise_representation_id IS NOT NULL;
class AddSolutionsPublishedOnExerciseAndUserIndex < ActiveRecord::Migration[7.2]
  disable_ddl_transaction!

  def up
    return if Rails.env.production?

    add_index :solutions, %i[exercise_id user_id],
      name: "index_solutions_published_on_exercise_and_user",
      include: %i[id published_exercise_representation_id],
      where: "status = 3 AND published_exercise_representation_id IS NOT NULL",
      algorithm: :concurrently, if_not_exists: true
  end

  def down
    return if Rails.env.production?

    remove_index :solutions, name: "index_solutions_published_on_exercise_and_user",
      algorithm: :concurrently, if_exists: true
  end
end
