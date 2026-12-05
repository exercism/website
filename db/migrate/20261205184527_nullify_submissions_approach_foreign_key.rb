# Removing an approach keeps its submissions, and their approach_id becomes NULL.
# Deleting an exercise representation sets solutions.published_exercise_representation_id
# to NULL. The DDL below was run on production by hand on 2026-12-05 (10:04 UTC):
#
#   SET SESSION foreign_key_checks = 0;
#   ALTER TABLE submissions ADD CONSTRAINT fk_rails_11f590a62f FOREIGN KEY (approach_id) REFERENCES exercise_approaches (id) ON DELETE SET NULL, ALGORITHM=INPLACE, LOCK=NONE;
#   ALTER TABLE solutions ADD CONSTRAINT fk_rails_3d3fa40f89 FOREIGN KEY (published_exercise_representation_id) REFERENCES exercise_representations (id) ON DELETE SET NULL, ALGORITHM=INPLACE, LOCK=NONE;
class NullifySubmissionsApproachForeignKey < ActiveRecord::Migration[7.1]
  def up
    return if Rails.env.production?

    remove_foreign_key :submissions, :exercise_approaches, column: :approach_id, if_exists: true
    add_foreign_key :submissions, :exercise_approaches, column: :approach_id, on_delete: :nullify
    remove_foreign_key :solutions, :exercise_representations, column: :published_exercise_representation_id, if_exists: true
    add_foreign_key :solutions, :exercise_representations, column: :published_exercise_representation_id, on_delete: :nullify
  end

  def down
    return if Rails.env.production?

    remove_foreign_key :submissions, :exercise_approaches, column: :approach_id, if_exists: true
    add_foreign_key :submissions, :exercise_approaches, column: :approach_id
    remove_foreign_key :solutions, :exercise_representations, column: :published_exercise_representation_id, if_exists: true
    add_foreign_key :solutions, :exercise_representations, column: :published_exercise_representation_id
  end
end
