# Removing an approach keeps its submissions, and their approach_id becomes NULL.
# Production gets the foreign key by hand, as:
#
#   SET SESSION foreign_key_checks = 0;
#   ALTER TABLE submissions ADD CONSTRAINT fk_rails_11f590a62f FOREIGN KEY (approach_id) REFERENCES exercise_approaches (id) ON DELETE SET NULL, ALGORITHM=INPLACE, LOCK=NONE;
class NullifySubmissionsApproachForeignKey < ActiveRecord::Migration[7.1]
  def up
    return if Rails.env.production?

    remove_foreign_key :submissions, :exercise_approaches, column: :approach_id, if_exists: true
    add_foreign_key :submissions, :exercise_approaches, column: :approach_id, on_delete: :nullify
  end

  def down
    return if Rails.env.production?

    remove_foreign_key :submissions, :exercise_approaches, column: :approach_id, if_exists: true
    add_foreign_key :submissions, :exercise_approaches, column: :approach_id
  end
end
