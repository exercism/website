class CreateForumThreadAnonymousViews < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    create_table :forum_thread_anonymous_views do |t|
      t.references :thread, null: false, foreign_key: { to_table: :forum_threads }, index: false
      t.string :visitor_hash, null: false, limit: 64

      t.timestamps

      t.index %i[thread_id visitor_hash], unique: true
    end
  end
end
