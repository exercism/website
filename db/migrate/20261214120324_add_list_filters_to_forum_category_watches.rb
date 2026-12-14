class AddListFiltersToForumCategoryWatches < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    change_table :forum_category_watches, bulk: true do |t|
      t.references :track, foreign_key: true, index: false
      t.references :exercise, foreign_key: true, index: false
      t.string :locale
      t.boolean :general, null: false, default: false
    end

    # Most watches have no track, exercise or locale, and two of those for the
    # same category must still count as duplicates.
    add_index :forum_category_watches, %i[user_id category track_id exercise_id locale general],
      unique: true, nulls_not_distinct: true, name: "index_forum_category_watches_on_user_id_and_list"
    remove_index :forum_category_watches, %i[user_id category], unique: true
  end
end
