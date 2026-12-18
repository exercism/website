class AddStatusToTrackConcepts < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    add_column :track_concepts, :status, :integer, limit: 2, default: 1, null: false
  end
end
