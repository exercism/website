# One person in a conversation. last_read_message_id is the id of the latest
# message they have read, so every message with a higher id is unread. A
# muted conversation sends them no emails and adds nothing to their unread
# count.
class Conversation::Participant < ApplicationRecord
  belongs_to :conversation
  belongs_to :user

  scope :unmuted, -> { where(muted: false) }
end
