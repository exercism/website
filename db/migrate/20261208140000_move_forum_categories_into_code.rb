# The forum's categories are now defined in code (Forum::Category), so threads,
# drafts and category watches store a category's key in place of the id of a
# row in forum_categories, and that table goes.
class MoveForumCategoriesIntoCode < ActiveRecord::Migration[7.2]
  # Each category's path when the table was dropped, and its key in code.
  KEYS = {
    "announcements-and-behind-the-scenes" => "announcements",
    "programming" => "programming",
    "bugs-and-problems" => "support",
    "bugs-and-problems/translation" => "support_translation",
    "bugs-and-problems/accessibility" => "support_accessibility",
    "bugs-and-problems/content" => "support_content",
    "bugs-and-problems/account" => "support_account",
    "bugs-and-problems/other" => "support_other",
    "building-exercism" => "building",
    "off-topic" => "off_topic",
    "bootcamp" => "bootcamp"
  }.freeze

  TABLES = %i[forum_threads forum_category_watches forum_drafts].freeze

  def up
    return if Rails.env.production?

    TABLES.each do |table|
      add_column table, :category, :string
      copy_keys(table)
    end

    # Only development databases have rows here. A thread in a category that
    # isn't in code goes to Off-topic, and a watch of one goes.
    execute "UPDATE forum_threads SET category = 'off_topic' WHERE category IS NULL"
    execute "DELETE FROM forum_category_watches WHERE category IS NULL"

    TABLES.each { |table| remove_reference table, :category, index: true, foreign_key: { to_table: :forum_categories } }
    change_column_null :forum_threads, :category, false
    change_column_null :forum_category_watches, :category, false
    add_index :forum_threads, %i[category last_posted_at]
    add_index :forum_category_watches, %i[user_id category], unique: true
    add_index :forum_category_watches, :category

    drop_table :forum_categories
  end

  def down = raise ActiveRecord::IrreversibleMigration

  private
  def copy_keys(table)
    keys = KEYS.map { |path, key| "(#{connection.quote(path)}, #{connection.quote(key)})" }.join(", ")
    execute <<~SQL.squish
      UPDATE #{table} SET category = keys.key
      FROM forum_categories c
        LEFT JOIN forum_categories p ON p.id = c.parent_id
        JOIN (VALUES #{keys}) keys(path, key) ON keys.path = concat_ws('/', p.slug, c.slug)
      WHERE c.id = #{table}.category_id
    SQL
  end
end
