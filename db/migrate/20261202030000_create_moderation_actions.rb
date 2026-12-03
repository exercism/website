class CreateModerationActions < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    create_table :moderation_actions do |t|
      t.belongs_to :actor, null: false, foreign_key: { to_table: :users }
      t.belongs_to :user, null: false, foreign_key: true
      t.references :subject, polymorphic: true, null: true
      t.string :action, null: false
      t.text :reason

      t.timestamps
    end
  end
end
