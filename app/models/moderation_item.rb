# One reason a moderator needs to look at a user or at something the user wrote.
class ModerationItem < ApplicationRecord
  enum :source, { jev: 0, report: 1, system: 2 }, prefix: :from
  # author_disabled only applies to open items about a post. While the post's author is disabled, the item waits
  # outside the queue, and if the author is enabled again, it goes back to open. Decided items keep their state.
  enum :state, { open: 0, resolved: 1, dismissed: 2, author_disabled: 3 }, prefix: :state

  belongs_to :subject, polymorphic: true
  # The saved record that caused the item. An item about a post has the post as both its subject and its record.
  belongs_to :record, polymorphic: true, optional: true
  belongs_to :user
  belongs_to :reporter, class_name: "User", optional: true
  belongs_to :resolved_by, class_name: "User", optional: true

  scope :open_items, -> { where(state: :open) }
  scope :undecided, -> { where(state: %i[open author_disabled]) }
  scope :for_users, -> { where(subject_type: "User") }
  scope :for_content, -> { where.not(subject_type: "User") }
  # The items this moderator can open: neither the item's subject nor its record
  # is one they can't open (see Moderatable.moderation_unreadable_by).
  scope :readable_by, lambda { |moderator|
    Moderation.content_classes.reduce(all) do |items, klass|
      unreadable = klass.moderation_unreadable_by(moderator)
      next items if unreadable.nil?

      ids = unreadable.select(:id).to_sql
      items.where(<<~SQL.squish, type: klass.name)
        NOT (moderation_items.subject_type = :type AND moderation_items.subject_id IN (#{ids}))
        AND (moderation_items.record_type IS NULL OR NOT (moderation_items.record_type = :type AND moderation_items.record_id IN (#{ids})))
      SQL
    end
  }

  def user_item? = subject_type == "User"

  # An item about an edit, such as a forum thread's new title, keeps the text it
  # replaced. Moderators decide on the edit, and nothing else changes.
  def replacement? = !replaced_text.nil?

  def close!(state:, actor:, resolution: nil)
    update!(state:, resolution:, resolved_by: actor, resolved_at: Time.current)
  end
end
