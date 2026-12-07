class DropBootcampTables < ActiveRecord::Migration[7.2]
  # Tables with foreign keys to other bootcamp tables come first.
  # user_bootcamp_data stays, because the Jiki API reads it. The projects,
  # exercises, solutions, submissions and custom functions stay, because the
  # bootcamp data download in settings reads them.
  TABLES = %i[
    bootcamp_exercise_concepts
    bootcamp_user_projects
    bootcamp_drawings
    bootcamp_concepts
    bootcamp_levels
    bootcamp_settings
  ].freeze

  def up
    return if Rails.env.production?

    TABLES.each { |table| drop_table table, if_exists: true }
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
