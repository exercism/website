# Disabling a user hides everything they wrote: each record moves to the
# author_disabled status, and keeps the status it had in
# moderation_status_before_author_disabled, so enabling the user can give it
# back (see Moderation::RestoreContentByAuthor).
# The records are updated by primary key in batches, so no statement holds
# many rows' locks for long.
class Moderation::HideContentByAuthor
  include Mandate

  BATCH_SIZE = 1000

  initialize_with :user

  def call
    Moderation.content_classes.each { |klass| hide!(klass) }
  end

  private
  def hide!(klass)
    ids = klass.where(klass.moderation_author_column => user.id).where.not(moderation_status: :author_disabled).pluck(:id)

    ids.each_slice(BATCH_SIZE) do |batch|
      klass.where(id: batch).where.not(moderation_status: :author_disabled).update_all(<<~SQL.squish)
        moderation_status_before_author_disabled = moderation_status,
        moderation_status = #{klass.moderation_statuses[:author_disabled]}
      SQL
    end
  end
end
