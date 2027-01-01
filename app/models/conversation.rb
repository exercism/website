class Conversation < ApplicationRecord
  SUPER_TRUSTED_ROLES = %i[maintainer maintainer_admin admin supermentor moderator].freeze

  UNREACHABLE_USER_IDS = [User::SYSTEM_USER_ID, User::GHOST_USER_ID].freeze

  has_many :participants, class_name: "Conversation::Participant", dependent: :delete_all
  has_many :users, through: :participants
  # Destroy each message, so its uploaded image references are destroyed too.
  has_many :messages, class_name: "Conversation::Message", dependent: :destroy

  # Hash the ids, so a large group's key still fits in the unique index.
  def self.participants_key_for(users)
    ids = users.map { |user| user.is_a?(User) ? user.id : user }.uniq.sort
    Digest::SHA256.hexdigest(ids.join(","))
  end

  def self.available_to?(user) = Site::Settings.messages_enabled? || !!user&.admin?

  def self.super_trusted?(user) = user.maintainer? || user.supermentor? || user.moderator?

  def self.may_start_any?(user) = user.admin? || super_trusted?(user)

  def self.may_start?(user, recipients)
    return false if recipients.any? { |recipient| UNREACHABLE_USER_IDS.include?(recipient.id) }
    return true if user.admin?

    super_trusted?(user) && recipients.all? { |recipient| super_trusted?(recipient) }
  end

  def participant?(user) = user.present? && participants.exists?(user_id: user.id)
end
