class AddReplacedTextToModerationItems < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    add_column :moderation_items, :replaced_text, :text, null: true
  end
end
