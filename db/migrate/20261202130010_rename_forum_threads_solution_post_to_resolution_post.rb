class RenameForumThreadsSolutionPostToResolutionPost < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    rename_column :forum_threads, :solution_post_id, :resolution_post_id
  end
end
