class RenameForumThreadsClosedAtToLockedAt < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    rename_column :forum_threads, :closed_at, :locked_at
  end
end
