class User::Notification < ApplicationRecord
  include IsParamaterisedSTI
  include Emailable
  extend Mandate::Memoize

  self.class_suffix = :notification
  self.i18n_category = :notifications

  belongs_to :user

  # If track or exercise is set, it means that this is a
  # notification *about* that track and/or exercise and that
  # the blue notification dot should propogate everywhere
  belongs_to :track, optional: true
  belongs_to :exercise, optional: true

  enum :status, { pending: 0, unread: 1, read: 2, email_only: 3 }

  scope :pending_or_unread, -> { where(status: %i[pending unread]) }
  # Notifications about content that is still held, as held_for_moderation? says. One EXISTS per content
  # class, looked up by primary key for each of the user's notifications, so it stays cheap for a user with many.
  scope :held_for_moderation, -> { where(held_for_moderation_condition) }
  scope :not_held_for_moderation, -> { where(Arel::Nodes::Not.new(held_for_moderation_condition)) }
  scope :visible, -> { where(status: %i[unread read]) }

  # The notifications about a piece of content, or about any content written by a user.
  def self.about_moderated(subject)
    return about_moderated_content(subject.class, subject.id) unless subject.is_a?(User)

    Moderation.content_classes.map do |klass|
      about_moderated_content(klass, klass.where(klass.moderation_author_column => subject.id).select(:id))
    end.reduce(:or)
  end

  def self.held_for_moderation_condition
    Moderation.content_classes.map do |klass|
      matching = klass.holding_notifications.where(klass.arel_table[:id].eq(arel_table[:moderated_content_id]))
      arel_table[:moderated_content_type].eq(klass.polymorphic_name).and(matching.arel.exists)
    end.reduce(:or)
  end

  private_class_method def self.about_moderated_content(klass, ids)
    where(moderated_content_type: klass.polymorphic_name, moderated_content_id: ids)
  end

  before_validation on: :create do
    self.uuid = SecureRandom.compact_uuid
    self.path = "/#{url.split('/')[3..].join('/')}"
    self.moderated_content_type = moderated_content&.class&.polymorphic_name
    self.moderated_content_id = moderated_content&.id
  end

  memoize
  def email_type
    type.gsub(/_notification$/, '')
  end

  memoize
  def email_communication_preferences_key = "email_on_#{type}"

  def email_should_send?
    unread? || email_only?
  end

  # If moderation takes a notification back, it goes back to pending, and its scheduled email waits.
  # When the notification is released, User::Notification::Activate schedules the email again.
  def email_held? = pending?

  def status = super.to_sym

  # Subclasses return the content that a moderator may still reject. The notification waits until it is cleared.
  def moderated_content = nil

  def held_for_moderation?
    content = moderated_content
    content.respond_to?(:holds_notifications?) && content.holds_notifications?
  end

  def read!
    update_columns(
      status: :read,
      read_at: Time.current
    )
  end

  def cacheable_rendering_data
    {
      uuid:,
      url:,
      # Email-only notifications are never listed on the site, so they have no text
      text: (text unless email_only?),
      created_at: created_at.iso8601,
      image_type:,
      image_url:
    }
  end

  def non_cacheable_rendering_data
    {
      is_read: read?,
      # This could go into cacheable but I don't want to have
      # to recache everything just for this, so I'm putting it here.
      icon_filter:

    }
  end

  def image_url = "#{Rails.application.config.action_controller.asset_host}#{compute_asset_path(image_path)}"
  def icon_filter = "textColor6"

  private
  memoize
  def type
    self.class.name.underscore.split('/').last
  end
end
