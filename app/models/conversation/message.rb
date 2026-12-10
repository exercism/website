# A message in a conversation, written in Markdown. Its author can edit and
# delete it. Messages are private, so they don't go through moderation.
class Conversation::Message < ApplicationRecord
  include UsesUploadedImages

  MAX_LENGTH = 20_000

  belongs_to :conversation
  belongs_to :user

  validates :content_markdown, presence: true, length: { maximum: MAX_LENGTH }

  before_save :render_content_html, if: :content_markdown_changed?
  # Messages imported from Discourse show images copied into uploaded images.
  uploaded_images_in :content_markdown

  def edited? = edited_at.present?

  # Used by messages:rerender. It leaves updated_at alone, so the message doesn't look edited.
  def render_content_html! = update_column(:content_html, Markdown::ParseForConversations.(content_markdown))

  private
  def render_content_html
    self.content_html = Markdown::ParseForConversations.(content_markdown)
  end
end
