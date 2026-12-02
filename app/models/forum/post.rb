class Forum::Post < ApplicationRecord
  PER_PAGE = 20

  belongs_to :thread, class_name: "Forum::Thread", counter_cache: :posts_count
  belongs_to :user
  belongs_to :reply_to_post, class_name: "Forum::Post", optional: true

  has_many :revisions, -> { order(:number) }, class_name: "Forum::PostRevision", inverse_of: :post, dependent: :destroy
  has_many :likes, class_name: "Forum::Like", dependent: :destroy

  # A deleted post is hidden from everyone but its author, who sees it marked
  # as deleted. Its number stays taken, so links to later posts still work.
  scope :not_deleted, -> { where(deleted_at: nil) }
  scope :visible_to, ->(user) { user ? where(deleted_at: nil).or(where(user_id: user.id)) : not_deleted }

  validates :content_markdown, presence: true, length: { maximum: 100_000 }

  before_save :render_content_html, if: :content_markdown_changed?

  # Used by forum:rerender_posts. It leaves updated_at alone, so the post doesn't look edited.
  def render_content_html! = update_column(:content_html, Forum::Post::RenderMarkdown.(content_markdown))

  def deleted? = deleted_at.present?
  def author?(user) = user.present? && user.id == user_id

  def visible_to?(user) = thread.visible_to?(user) && (!deleted? || author?(user))

  # A post can be deleted by whoever can edit it.
  def editable_by?(user) = author?(user) && !deleted? && !thread.deleted? && thread.accepts_edits_from?(user)
  alias deletable_by? editable_by?
  def solution? = thread.solution_post_id == id

  private
  def render_content_html
    self.content_html = Forum::Post::RenderMarkdown.(content_markdown)
  end
end
