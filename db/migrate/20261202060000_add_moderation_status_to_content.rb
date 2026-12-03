class AddModerationStatusToContent < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    %i[mentor_discussion_posts solution_comments mentor_requests].each do |table|
      # Existing rows get 0 (skipped), as they existed before moderation.
      add_column table, :moderation_status, :integer, limit: 1, null: false, default: 0

      # New rows start as 1 (unclassified) until Moderation::HandleContent sets their status.
      change_column_default table, :moderation_status, from: 0, to: 1
    end
  end
end
