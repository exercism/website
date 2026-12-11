# A private conversation on /messages, between two people or a group. There is
# one conversation for each set of people, and nobody can join once it has
# started. Everyone in it can read and reply.
#
# These are separate from the AI assistant's chat messages in the editor.
class Conversation < ApplicationRecord
  # Super-trusted people (maintainers, supermentors and moderators) can start
  # a conversation with each other. Admins can start one with anyone. The
  # roles that make someone super-trusted, as User::Roles defines them:
  # maintainer? also covers maintainer admins and admins, and moderator?
  # covers admins.
  SUPER_TRUSTED_ROLES = %i[maintainer maintainer_admin admin supermentor moderator].freeze

  # Nobody reads the system user's or the ghost user's messages.
  UNREACHABLE_USER_IDS = [User::SYSTEM_USER_ID, User::GHOST_USER_ID].freeze

  has_many :participants, class_name: "Conversation::Participant", dependent: :delete_all
  has_many :users, through: :participants
  # Destroying each message destroys its references to uploaded images.
  has_many :messages, class_name: "Conversation::Message", dependent: :destroy

  # The key for a set of people. It is the same whatever order the people come
  # in. It is a digest of their sorted ids ("12,345,6789"), so that a large
  # group's key still fits in the unique index.
  def self.participants_key_for(users)
    ids = users.map { |user| user.is_a?(User) ? user.id : user }.uniq.sort
    Digest::SHA256.hexdigest(ids.join(","))
  end

  # Until messages open (Site::Settings.messages_enabled?), they are only
  # there for admins to check, and everyone else gets a 404.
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
