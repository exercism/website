class CreateModerationChecks < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    create_table :moderation_checks do |t|
      t.references :user, null: false, foreign_key: true
      t.references :record, polymorphic: true, null: true
      t.integer :result_status, limit: 1, null: false
      t.jsonb :scores, null: false
      t.string :flagged_question

      t.datetime :created_at, null: false
    end
  end
end
