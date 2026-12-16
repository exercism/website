class CreateTasks < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    create_table :tasks do |t|
      t.string :uuid, null: false, index: { unique: true }
      t.string :title, null: false

      t.timestamps
    end

    create_table :task_items do |t|
      t.belongs_to :task, null: false, foreign_key: { on_delete: :cascade }
      t.references :item, polymorphic: true, null: false, index: { unique: true }

      t.timestamps
    end

    create_table :task_people do |t|
      t.belongs_to :task, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.belongs_to :user, null: false, foreign_key: { on_delete: :cascade }
      t.integer :role, limit: 2, null: false

      t.timestamps
      t.index %i[task_id role user_id], unique: true
    end

    create_table :task_watches do |t|
      t.belongs_to :task, null: false, foreign_key: { on_delete: :cascade }
      t.belongs_to :user, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.boolean :watching, null: false, default: true

      t.timestamps
      t.index %i[user_id task_id], unique: true
    end
  end
end
