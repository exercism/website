class RemoveUnusedForeignKeysToUsers < ActiveRecord::Migration[7.2]
  # No code uses these tables any more, so nothing deletes their rows when a
  # user is deleted. Without these foreign keys, the rows no longer stop it.
  def change
    return if Rails.env.production?

    remove_foreign_key :solution_tags, :users, column: :user_id, name: "fk_rails_162648ec79"
    remove_foreign_key :team_invitations, :users, column: :invited_by_id, name: "fk_rails_654806c772"
  end
end
