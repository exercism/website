# A mailshot to a track's students reads the track's user_tracks 100 at a time
# in id order. With this index, each batch starts from the last id of the batch
# before it. Without it, Postgres walked the primary key, which for a new track
# meant reading almost the whole table before the first match.
#
# It is created on production by hand, with the same name and definition:
#
#   CREATE INDEX CONCURRENTLY index_user_tracks_on_track_id_and_id
#     ON user_tracks (track_id, id);
class AddUserTracksTrackIdAndIdIndex < ActiveRecord::Migration[7.2]
  disable_ddl_transaction!

  def up
    return if Rails.env.production?

    add_index :user_tracks, %i[track_id id], name: "index_user_tracks_on_track_id_and_id",
      algorithm: :concurrently, if_not_exists: true
  end

  def down
    return if Rails.env.production?

    remove_index :user_tracks, name: "index_user_tracks_on_track_id_and_id", algorithm: :concurrently, if_exists: true
  end
end
