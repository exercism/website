# A rerun reads an exercise's submissions in chunks by id. With this index, each
# chunk starts from the last id of the chunk before it, so a late chunk is as
# fast as the first one.
#
# This is made on production by hand, with the same name and definition, using
# CREATE INDEX CONCURRENTLY. On production, the migration fails if it hasn't been.
class AddExerciseIdAndIdIndexToSubmissions < ActiveRecord::Migration[7.2]
  disable_ddl_transaction!

  def up
    return ensure_created_on_production! if Rails.env.production?

    add_index :submissions, %i[exercise_id id], name: "index_submissions_on_exercise_id_and_id",
      algorithm: :concurrently, if_not_exists: true
  end

  def ensure_created_on_production!
    return if index_name_exists?(:submissions, "index_submissions_on_exercise_id_and_id")

    raise "Create index_submissions_on_exercise_id_and_id on production before deploying"
  end

  def down
    return if Rails.env.production?

    remove_index :submissions, name: "index_submissions_on_exercise_id_and_id", algorithm: :concurrently, if_exists: true
  end
end
