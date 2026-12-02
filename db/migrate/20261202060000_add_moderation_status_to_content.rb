class AddModerationStatusToContent < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    %i[mentor_discussion_posts solution_comments mentor_requests].each do |table|
      add_column table, :moderation_status, :integer, limit: 1, null: false, default: 0
    end
  end
end
