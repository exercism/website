class DropGithubTasks < ActiveRecord::Migration[7.1]
  def up
    return if Rails.env.production?

    drop_table :github_tasks
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
