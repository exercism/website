# Postgres limits identifiers to 63 characters (MySQL allows 64), and index
# names must be unique across the whole schema (MySQL only needs them unique
# per table). Two index names were 64 characters long, and "uniq" and
# "sweeper" were each used on several tables.
class RenameIndexesForPostgres < ActiveRecord::Migration[7.1]
  def up
    return if Rails.env.production?

    rename_index :exercise_approach_introduction_contributorships,
      "index_exercise_approach_introduction_contributorships_on_user_id",
      "index_exercise_approach_intro_contributorships_on_user_id"
    rename_index :submission_representations,
      "index_submission_representations_on_submission_id_and_ast_digest",
      "index_submission_representations_on_submission_id_ast_digest"
    rename_index :exercise_practiced_concepts, "uniq", "index_exercise_practiced_concepts_uniq"
    rename_index :exercise_prerequisites, "uniq", "index_exercise_prerequisites_uniq"
    rename_index :exercise_taught_concepts, "uniq", "index_exercise_taught_concepts_uniq"
    rename_index :user_reputation_periods, "sweeper", "index_user_reputation_periods_sweeper"
    rename_index :user_reputation_tokens, "sweeper", "index_user_reputation_tokens_sweeper"
  end

  def down
    return if Rails.env.production?

    rename_index :exercise_approach_introduction_contributorships,
      "index_exercise_approach_intro_contributorships_on_user_id",
      "index_exercise_approach_introduction_contributorships_on_user_id"
    rename_index :submission_representations,
      "index_submission_representations_on_submission_id_ast_digest",
      "index_submission_representations_on_submission_id_and_ast_digest"
    rename_index :exercise_practiced_concepts, "index_exercise_practiced_concepts_uniq", "uniq"
    rename_index :exercise_prerequisites, "index_exercise_prerequisites_uniq", "uniq"
    rename_index :exercise_taught_concepts, "index_exercise_taught_concepts_uniq", "uniq"
    rename_index :user_reputation_periods, "index_user_reputation_periods_sweeper", "sweeper"
    rename_index :user_reputation_tokens, "index_user_reputation_tokens_sweeper", "sweeper"
  end
end
