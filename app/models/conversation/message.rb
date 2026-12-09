# A message in a conversation, written in Markdown. Its author can edit and
# delete it. Messages are private, so they don't go through moderation.
class Conversation::Message < ApplicationRecord
  MAX_LENGTH = 20_000

  belongs_to :conversation
  belongs_to :user

  validates :content_markdown, presence: true, length: { maximum: MAX_LENGTH }

  has_markdown_field :content, strip_h1: false, lower_heading_levels_by: 2, nofollow_links: true

  def edited? = edited_at.present?
end
