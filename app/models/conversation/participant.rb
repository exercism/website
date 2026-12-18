class Conversation::Participant < ApplicationRecord
  belongs_to :conversation
  belongs_to :user

  scope :unmuted, -> { where(muted: false) }
end
