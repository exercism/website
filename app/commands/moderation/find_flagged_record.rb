# A review item about a user doesn't store which record caused it. This command finds that record.
# If the record was flagged too, its own review item was created just before this one.
# Otherwise we look for a record by the user that still has the flagged text.
# Returns nil if the text was never saved, such as a mentor's first reply, or has changed since.
class Moderation::FindFlaggedRecord
  include Mandate

  WINDOW = 10.seconds

  initialize_with :item

  def call = content_item&.subject || record_with_flagged_text

  private
  def content_item
    ModerationItem.for_content.
      where(user_id: item.user_id, source: item.source, reporter_id: item.reporter_id).
      where(id: ...item.id, created_at: (item.created_at - WINDOW)..item.created_at).
      order(id: :desc).first
  end

  def record_with_flagged_text
    return if item.content_snapshot.blank?

    Moderation.content_classes.each do |klass|
      record = klass.where(klass.moderation_author_column => item.user_id, klass.moderation_text_column => item.content_snapshot).last
      return record if record
    end

    nil
  end
end
