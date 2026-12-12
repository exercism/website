class AddCreatedAtIndexToForumPosts < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    # Search scores only the newest posts that match a common word (see
    # Forum::Thread::Search). Reading back through this index finds them
    # after a few hundred posts, without reading every match.
    add_index :forum_posts, :created_at
  end
end
