class DropForumTags < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    remove_column :forum_drafts, :tag_names, :json

    drop_table :forum_thread_tags do |t|
      t.references :thread, null: false, foreign_key: { to_table: :forum_threads }, index: false
      t.references :tag, null: false, foreign_key: { to_table: :forum_tags }

      t.timestamps

      t.index %i[thread_id tag_id], unique: true
    end

    drop_table :forum_tags do |t|
      t.string :name, null: false
      t.integer :threads_count, null: false, default: 0

      t.timestamps

      t.index :name, unique: true
    end
  end
end
