class AddVisibleToForumThreads < ActiveRecord::Migration[7.2]
  def up
    return if Rails.env.production?

    # Whether a thread is in everyone's lists, so lists, counts and searches
    # don't work out the moderation rules for every thread they look at (see
    # Forum::Thread::UpdateVisibility).
    add_column :forum_threads, :visible, :boolean, null: false, default: true

    Forum::Thread.reset_column_information
    Forum::Thread::UpdateVisibilities.(Forum::Thread.all)
  end

  def down
    return if Rails.env.production?

    remove_column :forum_threads, :visible
  end
end
