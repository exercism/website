class AddReputationAwardedToForumThreads < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    add_column :forum_threads, :reputation_awarded, :boolean, default: false, null: false
    add_index :forum_threads, :last_posted_at, where: "reputation_awarded = false",
      name: "index_forum_threads_awaiting_reputation"
  end
end
