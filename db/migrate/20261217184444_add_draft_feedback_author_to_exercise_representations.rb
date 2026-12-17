# When a representer or exercise version changes, a representation's feedback
# is copied to the new representation as a draft. Storing who wrote it lets the
# feedback keep its author when a mentor later submits the draft.
#
# On production this is applied by hand:
#
#   SET lock_timeout = '5s';
#   ALTER TABLE exercise_representations ADD COLUMN draft_feedback_author_id bigint;
#   CREATE INDEX CONCURRENTLY index_exercise_representations_draft_feedback_author
#     ON exercise_representations (draft_feedback_author_id) WHERE draft_feedback_author_id IS NOT NULL;
#   ALTER TABLE exercise_representations ADD CONSTRAINT fk_rails_97c14f8de6
#     FOREIGN KEY (draft_feedback_author_id) REFERENCES users (id) NOT VALID;
#   ALTER TABLE exercise_representations VALIDATE CONSTRAINT fk_rails_97c14f8de6;
class AddDraftFeedbackAuthorToExerciseRepresentations < ActiveRecord::Migration[7.2]
  disable_ddl_transaction!

  def up
    return if Rails.env.production?

    add_column :exercise_representations, :draft_feedback_author_id, :bigint
    add_index :exercise_representations, :draft_feedback_author_id,
      name: "index_exercise_representations_draft_feedback_author",
      where: "draft_feedback_author_id IS NOT NULL",
      algorithm: :concurrently
    add_foreign_key :exercise_representations, :users, column: :draft_feedback_author_id, validate: false
    validate_foreign_key :exercise_representations, column: :draft_feedback_author_id
  end

  def down
    return if Rails.env.production?

    remove_foreign_key :exercise_representations, column: :draft_feedback_author_id
    remove_column :exercise_representations, :draft_feedback_author_id
  end
end
