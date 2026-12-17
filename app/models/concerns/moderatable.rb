# Include this in a model that holds text written by a user, such as a
# mentoring post. The table needs a `moderation_status` integer column.
#
# The model can set these class attributes:
# - moderation_author_column: the foreign key of the person who wrote it (default user_id)
# - moderation_text_column: the column that holds the text (default content_markdown)
# - moderation_label_key: names the translation of what moderators see this kind of record called
#   (default :post, in moderation.labels)
#
# The model can also define moderation_url, which links a moderator to the record where it is shown,
# and moderation_context, which tells a moderator what the record is, such as
# "Mentoring post to bob on Ruby: Two Fer".
module Moderatable
  extend ActiveSupport::Concern

  PENDING_HTML = "<p>This post is pending moderation.</p>".freeze

  # skipped: the author is trusted, or the post existed before moderation. Visible.
  # unclassified: Moderation::Moderate has not run yet. Hidden from others. The default for new rows.
  # unchecked_presume_unsafe: waiting for Jev, hidden from others. Untrusted authors.
  # unchecked_presume_safe: waiting for Jev, visible. Maturing authors.
  # checked: Jev passed it. Visible.
  # flagged: shown to others as pending moderation.
  # approved: a moderator cleared it. Visible.
  # rejected: hidden from others. Staff see it.
  # author_disabled: the author is disabled, so others see it as deleted. Enabling the author
  #   gives it back the status in moderation_status_before_author_disabled.
  MODERATION_STATUSES = {
    skipped: 0,
    unclassified: 1,
    unchecked_presume_unsafe: 2,
    unchecked_presume_safe: 3,
    checked: 4,
    flagged: 5,
    approved: 6,
    rejected: 7,
    author_disabled: 8
  }.freeze
  UNCHECKED_STATUSES = %i[unchecked_presume_unsafe unchecked_presume_safe].freeze
  VISIBLE_STATUSES = %i[skipped unchecked_presume_safe checked approved].freeze

  HOLDING_NOTIFICATIONS_STATUSES = %i[unclassified unchecked_presume_unsafe flagged rejected author_disabled].freeze

  VISIBLE = :visible
  PENDING = :pending
  HIDDEN = :hidden

  included do
    # Who is making a moderation decision, for the record's own follow-up
    # work. Moderation::UpdateContentStatus sets it.
    attr_accessor :moderation_actor

    enum :moderation_status, MODERATION_STATUSES, prefix: :moderation

    class_attribute :moderation_author_column, default: :user_id
    class_attribute :moderation_text_column, default: :content_markdown
    class_attribute :moderation_label_key, default: :post
    class_attribute :moderation_type

    has_many :moderation_items, as: :subject, dependent: nil
    before_destroy :settle_moderation_items!

    # The records whose notifications wait. Keep this in step with holds_notifications?.
    scope :holding_notifications, lambda {
      author_in_purgatory = User.in_purgatory.where(User.arel_table[:id].eq(arel_table[moderation_author_column]))
      where(moderation_status: HOLDING_NOTIFICATIONS_STATUSES).or(where(author_in_purgatory.arel.exists))
    }

    # The records that this person may see. Their own records always show.
    # Records of users in purgatory show too, as pending, so they are not filtered out here.
    scope :visible_to, lambda { |viewer|
      next all if viewer&.moderator?

      shown = where(moderation_status: VISIBLE_STATUSES + %i[flagged])
      shown = shown.or(where(moderation_author_column => viewer.id)) if viewer
      shown
    }
  end

  class_methods do
    def moderation_label = I18n.t("moderation.labels.#{moderation_label_key}")

    # The records this moderator can't open, as a scope, or nil if they can open
    # every record. The moderation pages leave these records out for them.
    def moderation_unreadable_by(_moderator) = nil

    # Moderation::UpdateUserStatus calls this after a user's status changes, with
    # the status they had before, so the model can update anything that depends
    # on it, such as what counts the user's records.
    def moderation_author_status_changed!(_user, **) = nil
  end

  def moderation_author = author
  def moderation_author_id = self[moderation_author_column]

  delegate :moderation_label, to: :class
  def moderation_text = public_send(moderation_text_column)

  def moderation_url = nil
  def moderation_context = moderation_label
  # Moderation::UpdateContentStatus calls this after it changes the record's status, so
  # the model can update anything that depends on it.
  def moderation_status_changed! = nil

  # What rejecting the record will do, which the moderation pages say before a
  # moderator confirms it. The page holds the wording for each, so it is
  # translated: :hidden, :deleted, :opening_post_cleared or :thread_deleted.
  def moderation_reject_consequence = :hidden

  # Called before the record is destroyed. A model can keep its items as the
  # moderators' record, as Forum::Post does.
  def settle_moderation_items! = moderation_items.destroy_all

  # What the record replies to, so the check can see the conversation. Most records reply to nothing.
  def moderation_replying_to = nil

  # The title of the thread the record is in, such as a forum thread or the exercise a mentoring discussion is about.
  def moderation_thread_title = nil

  # What another person sees. The author's state wins over the record's state.
  def moderation_visibility_for(viewer)
    return VISIBLE if viewer&.moderator?
    return VISIBLE if viewer && viewer.id == moderation_author.id
    return HIDDEN if hidden_from_others?
    return PENDING if pending_for_others?

    VISIBLE
  end

  # A moderator has not approved or rejected it, so a flag can still apply.
  def open_to_flagging? = !moderation_approved? && !moderation_rejected?

  # Jev has not looked at it yet.
  def awaiting_check? = moderation_status.to_sym.in?(UNCHECKED_STATUSES)

  def visible_to?(viewer) = moderation_visibility_for(viewer) != HIDDEN
  def pending_for?(viewer) = moderation_visibility_for(viewer) == PENDING

  # Notifications about this record wait until it is cleared.
  def holds_notifications?
    moderation_status.to_sym.in?(HOLDING_NOTIFICATIONS_STATUSES) || moderation_author.in_purgatory?
  end

  private
  def hidden_from_others?
    moderation_author_disabled? || moderation_rejected? || moderation_unclassified? || moderation_unchecked_presume_unsafe?
  end

  def pending_for_others? = moderation_author.in_purgatory? || moderation_flagged?
end
