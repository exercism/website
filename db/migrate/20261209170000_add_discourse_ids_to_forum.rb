class AddDiscourseIdsToForum < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    # The Discourse import (Forum::DiscourseImport::Run) finds what it imported
    # before by these ids, so that it can run again. An imported thread keeps
    # its Discourse topic's id as its own id too, so that old URLs map simply.
    add_column :forum_threads, :discourse_id, :bigint
    add_column :forum_threads, :discourse_updated_at, :datetime
    add_index :forum_threads, :discourse_id, unique: true

    add_column :forum_posts, :discourse_id, :bigint
    add_index :forum_posts, :discourse_id, unique: true

    add_column :uploaded_images, :discourse_id, :bigint
    add_index :uploaded_images, :discourse_id, unique: true
  end
end
