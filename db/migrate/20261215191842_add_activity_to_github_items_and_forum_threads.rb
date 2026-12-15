class AddActivityToGithubItemsAndForumThreads < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    %i[github_issues github_pull_requests forum_threads].each do |table|
      add_column table, :last_activity_at, :datetime, precision: 6, null: true
      add_column table, :agent_pending_since, :datetime, precision: 6, null: true
      add_index table, :agent_pending_since, where: "agent_pending_since IS NOT NULL"
    end

    %i[github_issues github_pull_requests].each do |table|
      add_column table, :private_repo, :boolean, default: false, null: false
      add_index table, %i[repo number]
    end
  end
end
