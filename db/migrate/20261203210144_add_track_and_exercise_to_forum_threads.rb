class AddTrackAndExerciseToForumThreads < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    add_reference :forum_threads, :track, null: true, foreign_key: true
    add_reference :forum_threads, :exercise, null: true, foreign_key: true

    # A draft remembers the slugs that the composer shows, so a draft can't
    # point at a track or exercise that was later removed.
    add_column :forum_drafts, :track_slug, :string
    add_column :forum_drafts, :exercise_slug, :string

    add_column :forum_categories, :moderators_only_threads, :boolean, null: false, default: false
    add_column :forum_categories, :track_specific, :boolean, null: false, default: false
  end
end
