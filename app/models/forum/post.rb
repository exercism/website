class Forum::Post < ApplicationRecord
  PER_PAGE = 20

  belongs_to :thread, class_name: "Forum::Thread", counter_cache: :posts_count
  belongs_to :user
  belongs_to :reply_to_post, class_name: "Forum::Post", optional: true

  has_many :revisions, -> { order(:number) }, class_name: "Forum::PostRevision", inverse_of: :post, dependent: :destroy
  has_many :likes, class_name: "Forum::Like", dependent: :destroy

  validates :content_markdown, presence: true, length: { maximum: 100_000 }

  before_save :render_content_html, if: :content_markdown_changed?

  # Used by forum:rerender_posts. It leaves updated_at alone, so the post doesn't look edited.
  def render_content_html! = update_column(:content_html, Forum::Post::RenderMarkdown.(content_markdown))

  def editable_by?(user) = user.present? && user.id == user_id && thread.accepts_edits_from?(user)
  def solution? = thread.solution_post_id == id

  private
  def render_content_html
    self.content_html = Forum::Post::RenderMarkdown.(content_markdown)
  end
end
