class CreateModerationItems < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    create_table :moderation_items do |t|
      t.references :subject, polymorphic: true, null: false
      t.belongs_to :user, null: false, foreign_key: true
      t.belongs_to :reporter, null: true, foreign_key: { to_table: :users }
      t.belongs_to :resolved_by, null: true, foreign_key: { to_table: :users }
      t.integer :source, limit: 1, null: false
      t.integer :state, limit: 1, null: false, default: 0
      t.string :resolution
      t.string :flagged_question
      t.text :reason
      t.text :content_snapshot
      t.datetime :resolved_at

      t.timestamps

      t.index %i[state id]
      t.index %i[reporter_id source created_at], name: "index_moderation_items_on_reporter_source_created"
    end
  end
end
