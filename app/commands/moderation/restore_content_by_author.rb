# Enabling a user again gives everything they wrote back the status it had
# before they were disabled (see Moderation::HideContentByAuthor).
class Moderation::RestoreContentByAuthor
  include Mandate

  initialize_with :user

  def call
    Moderation.content_classes.each { |klass| restore!(klass) }
  end

  private
  def restore!(klass)
    ids = klass.where(klass.moderation_author_column => user.id, moderation_status: :author_disabled).pluck(:id)

    ids.each_slice(Moderation::HideContentByAuthor::BATCH_SIZE) do |batch|
      klass.where(id: batch, moderation_status: :author_disabled).update_all(<<~SQL.squish)
        moderation_status = moderation_status_before_author_disabled,
        moderation_status_before_author_disabled = NULL
      SQL
    end
  end
end
