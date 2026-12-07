class RemoveBootcampForeignKeysToUsers < ActiveRecord::Migration[7.2]
  # The bootcamp tables stay, but the drawing and user project models are gone,
  # so nothing deletes those rows when a user is deleted. Without these foreign
  # keys, bootcamp rows can't block deleting a user's account.
  def up
    return if Rails.env.production?

    remove_foreign_key :bootcamp_custom_functions, :users, if_exists: true
    remove_foreign_key :bootcamp_drawings, :users, if_exists: true
    remove_foreign_key :bootcamp_user_projects, :users, if_exists: true
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
