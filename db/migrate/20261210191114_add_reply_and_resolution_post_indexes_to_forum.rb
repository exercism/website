class AddReplyAndResolutionPostIndexesToForum < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    add_index :forum_posts, :reply_to_post_id
    add_index :forum_threads, :resolution_post_id
  end
end
