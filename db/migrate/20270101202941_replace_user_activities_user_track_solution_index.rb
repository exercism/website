# A track page lists the user's five most recently active solutions on the
# track, by the highest activity id for each solution. With id in the index,
# Postgres reads each solution's highest id from the index alone, without
# visiting every activity row.
#
# It is created on production by hand, before the old index is dropped:
#
#   CREATE INDEX CONCURRENTLY index_user_activities_on_user_track_solution_and_id
#     ON user_activities (user_id, track_id, solution_id, id);
#   DROP INDEX CONCURRENTLY index_user_activities_on_user_id_and_track_id_and_solution_id;
class ReplaceUserActivitiesUserTrackSolutionIndex < ActiveRecord::Migration[7.2]
  disable_ddl_transaction!

  def up
    return if Rails.env.production?

    add_index :user_activities, %i[user_id track_id solution_id id],
      name: "index_user_activities_on_user_track_solution_and_id",
      algorithm: :concurrently, if_not_exists: true
    remove_index :user_activities, name: "index_user_activities_on_user_id_and_track_id_and_solution_id",
      algorithm: :concurrently, if_exists: true
  end

  def down
    return if Rails.env.production?

    add_index :user_activities, %i[user_id track_id solution_id],
      name: "index_user_activities_on_user_id_and_track_id_and_solution_id",
      algorithm: :concurrently, if_not_exists: true
    remove_index :user_activities, name: "index_user_activities_on_user_track_solution_and_id",
      algorithm: :concurrently, if_exists: true
  end
end
