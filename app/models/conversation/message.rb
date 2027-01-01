class Conversation::Message < ApplicationRecord
  include UsesUploadedImages

  MAX_LENGTH = 20_000

  belongs_to :conversation
  belongs_to :user

  validates :content_markdown, presence: true, length: { maximum: MAX_LENGTH }

  before_save :render_content_html, if: :content_markdown_changed?
  uploaded_images_in :content_markdown

  def edited? = edited_at.present?

  def fetch_link_titles_later
    return unless content_markdown.match?(Forum::Post::LINK)

    LinkTitle::FetchForContent.defer(self)
  end

  # Use update_column, so updated_at stays the same and the message doesn't look edited.
  def render_content_html! = update_column(:content_html, Markdown::ParseForConversations.(content_markdown))

  private
  def render_content_html
    self.content_html = Markdown::ParseForConversations.(content_markdown)
  end
end
