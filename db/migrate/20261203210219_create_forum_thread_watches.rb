class CreateForumThreadWatches < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    create_table :forum_thread_watches do |t|
      t.references :user, null: false, foreign_key: true
      t.references :thread, null: false, foreign_key: { to_table: :forum_threads }
      t.boolean :watching, null: false, default: true

      t.timestamps

      t.index %i[user_id thread_id], unique: true
    end
  end
end
