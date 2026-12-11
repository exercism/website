class CreateLinkTitles < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    # The titles of other sites' pages that posts and messages link to (see
    # LinkTitle). A failed fetch is kept with no title, so that it isn't tried
    # again straight away.
    create_table :link_titles do |t|
      t.text :url, null: false
      t.string :title
      t.datetime :fetched_at, null: false

      t.timestamps

      t.index :url, unique: true
    end
  end
end
