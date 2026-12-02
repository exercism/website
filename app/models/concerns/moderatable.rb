# Include this in a model that holds text written by a user, such as a
# mentoring post. The table needs a `moderation_status` integer column.
#
# The model can set these class attributes:
# - moderation_author_column: the foreign key of the person who wrote it (default user_id)
# - moderation_text_column: the column that holds the text (default content_markdown)
# - moderation_name: the suffix of its moderation commands, such as "DiscussionPost" for
#   Moderation::ApproveDiscussionPost
module Moderatable
  extend ActiveSupport::Concern

  PENDING_HTML = "<p>This post is pending moderation.</p>".freeze

  VISIBLE = :visible
  PENDING = :pending
  HIDDEN = :hidden

  included do
    enum :moderation_status, { none: 0, checking: 1, flagged: 2, approved: 3, rejected: 4 }, prefix: :moderation

    class_attribute :moderation_author_column, default: :user_id
    class_attribute :moderation_text_column, default: :content_markdown
    class_attribute :moderation_name

    has_many :moderation_items, as: :subject, dependent: :destroy

    scope :awaiting_moderator, -> { where(moderation_status: %i[checking flagged]) }

    # The records that this person may see. Their own records always show.
    # Records of users in purgatory show too, as pending, so they are not filtered out here.
    scope :visible_to, lambda { |viewer|
      next all if viewer&.moderator?

      column = moderation_author_column
      shown = where(moderation_status: %i[none approved flagged]).
        where.not(column => User.where(moderation_status: :disabled).select(:id))
      shown = shown.or(where(column => viewer.id)) if viewer
      shown
    }
  end

  def moderation_author = author

  def moderation_text = public_send(moderation_text_column)

  # For example, :approve gives Moderation::ApproveDiscussionPost.
  def moderation_command(verb) = "Moderation::#{verb.to_s.camelize}#{moderation_name}".constantize

  # What another person sees. The author's state wins over the record's state.
  def moderation_visibility_for(viewer)
    return VISIBLE if viewer&.moderator?
    return VISIBLE if viewer && viewer.id == moderation_author.id
    return HIDDEN if moderation_author.disabled? || moderation_rejected? || moderation_checking?
    return PENDING if moderation_author.in_purgatory? || moderation_flagged?

    VISIBLE
  end

  def visible_to?(viewer) = moderation_visibility_for(viewer) != HIDDEN
  def pending_for?(viewer) = moderation_visibility_for(viewer) == PENDING

  # Notifications about this record wait until it is cleared.
  def holds_notifications?
    moderation_checking? || moderation_flagged? || moderation_author.in_purgatory?
  end

  # The users who may have been notified about this record.
  def moderation_notification_user_ids = []
end
