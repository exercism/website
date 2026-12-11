class AddReputationQueuedAtToForumThreads < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    add_column :forum_threads, :reputation_queued_at, :datetime
  end
end
