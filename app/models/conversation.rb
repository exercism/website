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

  has_many :participants, class_name: "Conversation::Participant", dependent: :delete_all
  has_many :users, through: :participants
  has_many :messages, class_name: "Conversation::Message", dependent: :delete_all
  has_many :uploads, class_name: "Conversation::Upload", dependent: :destroy

  # The key for a set of people, such as "12,345,6789". It is the same
  # whatever order the people come in.
  def self.participants_key_for(users) = users.map { |user| user.is_a?(User) ? user.id : user }.uniq.sort.join(",")

  def self.super_trusted?(user) = user.maintainer? || user.supermentor? || user.moderator?

  def self.may_start_any?(user) = user.admin? || super_trusted?(user)

  def self.may_start?(user, recipients)
    return true if user.admin?

    super_trusted?(user) && recipients.all? { |recipient| super_trusted?(recipient) }
  end

  def participant?(user) = user.present? && participants.exists?(user_id: user.id)
end
