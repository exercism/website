# Disabling a user moves everything they wrote to the author_disabled
# moderation status, and enabling them again moves each record back to the
# status it had before, which this column holds (see
# Moderation::HideContentByAuthor and Moderation::RestoreContentByAuthor).
#
# Production skips this migration, so run the four ALTER statements by hand
# there. Adding a nullable column without a default only changes the catalog.
class AddModerationStatusBeforeAuthorDisabled < ActiveRecord::Migration[7.2]
  TABLES = %i[forum_posts mentor_discussion_posts solution_comments mentor_requests].freeze

  def change
    return if Rails.env.production?

    TABLES.each do |table|
      add_column table, :moderation_status_before_author_disabled, :integer, limit: 2
    end
  end
end
