# Production has these four foreign keys, and none of the objects removed below.
# The foreign keys that schema.rb has and production lacks
# (solutions.published_exercise_representation_id and submissions.approach_id)
# are added to production by hand.
class BringSchemaInLineWithProduction < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    add_foreign_key :bootcamp_user_projects, :bootcamp_projects, column: :project_id, if_not_exists: true
    add_foreign_key :bootcamp_user_projects, :users, if_not_exists: true
    add_foreign_key :solution_tags, :tracks, if_not_exists: true
    add_foreign_key :user_github_solution_syncers, :users, if_not_exists: true

    remove_foreign_key :solutions, :exercise_approaches, if_exists: true
    remove_index :solutions, :exercise_approach_id, name: "index_solutions_on_exercise_approach_id", if_exists: true
    remove_column :solutions, :exercise_approach_id, :bigint, if_exists: true

    remove_index :exercise_representations, [:exercise_id, :representer_version, :feedback_added_at],
      name: "search_ex_4", order: { representer_version: :desc, feedback_added_at: :desc }, if_exists: true
    remove_index :exercise_representations, [:exercise_id, :representer_version, :feedback_added_at],
      name: "search_ex_5", order: { representer_version: :desc }, if_exists: true
    remove_index :user_data, [:bootcamp_attendee, :user_id], name: "index_user_data__bootcamp_attendees", if_exists: true
    remove_index :user_data, [:bootcamp_mentor, :user_id], name: "index_user_data__bootcamp_mentors", if_exists: true
  end
end
