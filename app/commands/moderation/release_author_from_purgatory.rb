# If an approved post was the only reason its author is in purgatory, the two were linked,
# so the author goes back to normal. They aren't approved, so Jev keeps checking what they write.
class Moderation::ReleaseAuthorFromPurgatory
  include Mandate

  REASON = "The only post that was flagged was approved.".freeze

  initialize_with :record, :actor

  def call
    return unless author.in_purgatory?
    return if other_reasons?

    ActiveRecord::Base.transaction do
      dismiss_items!
      release_author!
    end
  end

  private
  # Every open item about the author points at this post, so a moderator has decided all of them.
  def dismiss_items!
    open_author_items.each { |item| item.close!(state: :dismissed, actor:) }
  end

  def release_author! = Moderation::UpdateUserStatus.(author, :none, actor, reason: REASON)
  def other_reasons? = open_author_items.any? { |item| item.record != record }

  memoize
  def open_author_items = ModerationItem.open_items.where(user: author).includes(:record).to_a

  memoize
  def author = record.moderation_author
end
