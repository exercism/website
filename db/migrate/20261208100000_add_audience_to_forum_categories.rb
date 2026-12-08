class AddAudienceToForumCategories < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    # Limits a category to one group of users, such as the people who took
    # part in the bootcamp (see Forum::Category).
    add_column :forum_categories, :audience, :integer, limit: 2, default: 0, null: false
  end
end
