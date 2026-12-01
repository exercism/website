class DropBootcampTables < ActiveRecord::Migration[7.2]
  # Tables with foreign keys to other bootcamp tables come first.
  # user_bootcamp_data stays, because the Jiki API reads it.
  TABLES = %i[
    bootcamp_submissions
    bootcamp_exercise_concepts
    bootcamp_solutions
    bootcamp_user_projects
    bootcamp_custom_functions
    bootcamp_drawings
    bootcamp_exercises
    bootcamp_projects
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
