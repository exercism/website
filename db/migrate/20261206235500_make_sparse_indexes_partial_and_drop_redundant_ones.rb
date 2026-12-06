# Each of these columns is empty on over 97% of rows, and every query that
# uses them looks for a value (= or IS NOT NULL), so the indexes only need the
# rows that have one. A unique partial index enforces the same uniqueness,
# because NULLs never conflict.
#
# The dropped solutions and submissions indexes are covered by longer indexes
# that start with the same columns, apart from fk_rails_4cc89d0b11
# (approved_by_id), which nothing reads.
#
# These changes are made on production by hand, with the same names and
# definitions, using CREATE INDEX CONCURRENTLY and DROP INDEX CONCURRENTLY.
class MakeSparseIndexesPartialAndDropRedundantOnes < ActiveRecord::Migration[7.2]
  disable_ddl_transaction!

  PARTIAL = [
    [:user_data, %i[show_on_supporters_page first_donated_at user_id], "index_user_data_supporters-page", :first_donated_at, false],
    [:user_data, %i[first_donated_at], "index_user_data_on_first_donated_at", :first_donated_at, false],
    [:user_data, %i[stripe_customer_id], "index_user_data_on_stripe_customer_id", :stripe_customer_id, true],
    [:user_data, %i[paypal_payer_id], "index_user_data_on_paypal_payer_id", :paypal_payer_id, true],
    [:user_data, %i[discord_uid], "index_user_data_on_discord_uid", :discord_uid, true],
    [:user_data, %i[sign_up_track_id], "index_user_data_on_sign_up_track_id", :sign_up_track_id, false],
    [:submission_representations, %i[mentored_by_id], "index_submission_representations_on_mentored_by_id", :mentored_by_id, false],
    [:submission_representations, %i[mentor_id], "index_submission_representations_on_mentor_id", :mentor_id, false],
    [:users, %i[reset_password_token], "index_users_on_reset_password_token", :reset_password_token, true],
    [:users, %i[unconfirmed_email], "index_users_on_unconfirmed_email", :unconfirmed_email, false]
  ].freeze
  private_constant :PARTIAL

  DROPPED = {
    user_data: %w[index_user_data__supporters-page],
    solutions: %w[
      fk_rails_4cc89d0b11 fk_rails_8c0841e614 index_solutions_on_exercise_id_and_status
      index_solutions_other_solutions index_solutions_on_user_id_and_status
    ],
    submissions: %w[index_submissions_on_track_id]
  }.freeze
  private_constant :DROPPED

  def up
    return if Rails.env.production?

    PARTIAL.each do |table, columns, name, column, unique|
      remove_index table, name:, algorithm: :concurrently, if_exists: true
      add_index table, columns, name:, unique:, where: "#{column} IS NOT NULL", algorithm: :concurrently
    end

    DROPPED.each do |table, names|
      names.each { |name| remove_index table, name:, algorithm: :concurrently, if_exists: true }
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
