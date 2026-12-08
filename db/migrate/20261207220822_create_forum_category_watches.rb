class CreateForumCategoryWatches < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    create_table :forum_category_watches do |t|
      t.references :user, null: false, foreign_key: true
      t.references :category, null: false, foreign_key: { to_table: :forum_categories }

      t.timestamps

      t.index %i[user_id category_id], unique: true
    end
  end
end
