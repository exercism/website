class Forum::Post < ApplicationRecord
  PER_PAGE = 20

  belongs_to :thread, class_name: "Forum::Thread", counter_cache: :posts_count
  belongs_to :user
  belongs_to :reply_to_post, class_name: "Forum::Post", optional: true

  has_many :revisions, -> { order(:number) }, class_name: "Forum::PostRevision", inverse_of: :post, dependent: :destroy
  has_many :likes, class_name: "Forum::Like", dependent: :destroy

  validates :content_markdown, presence: true, length: { maximum: 100_000 }

  # Posts are written by anyone, so their links get rel="nofollow".
  MARKDOWN_OPTIONS = { strip_h1: false, lower_heading_levels_by: 1, nofollow_links: true }.freeze
  has_markdown_field :content, MARKDOWN_OPTIONS

  def self.render_markdown(markdown) = Markdown::Parse.(markdown.to_s, **MARKDOWN_OPTIONS)

  def editable_by?(user) = user.present? && user.id == user_id
  def solution? = thread.solution_post_id == id
end
