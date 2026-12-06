class Forum::Post < ApplicationRecord
  PER_PAGE = 20

  # Postgres keeps search_vector up to date for the search (see Forum::Thread::Search).
  # Leaving it out stops every query from loading it, and it is as large as the post.
  self.ignored_columns += %w[search_vector]

  belongs_to :thread, class_name: "Forum::Thread", counter_cache: :posts_count
  belongs_to :user
  belongs_to :reply_to_post, class_name: "Forum::Post", optional: true

  has_many :revisions, -> { order(:number) }, class_name: "Forum::PostRevision", inverse_of: :post, dependent: :destroy
  has_many :likes, class_name: "Forum::Like", dependent: :destroy

  # A deleted reply stays in its place as a placeholder, as on Discourse. Only
  # moderators can see what it said. Its number stays taken, so links still work.
  scope :not_deleted, -> { where(deleted_at: nil) }

  # The posts in the threads the user can see (see Forum::Thread.visible_to).
  # Deleted posts are included, and Forum::SerializePost turns them into
  # placeholders for everyone but moderators.
  scope :visible_to, ->(user) { Forum.moderator?(user) ? all : where(thread_id: Forum::Thread.visible_to(user).select(:id)) }

  validates :content_markdown, presence: true, length: { maximum: 100_000 }

  before_save :render_content_html, if: :content_markdown_changed?

  # Used by forum:rerender_posts. It leaves updated_at alone, so the post doesn't look edited.
  def render_content_html! = update_column(:content_html, Forum::Post::RenderMarkdown.(content_markdown))

  # Copies the images from other sites into our uploads, in a job (see
  # Forum::Post::CopyRemoteImages). A post with no image syntax skips the job.
  # The job waits for the transaction that saved the post, if there is one.
  def copy_remote_images_later
    return unless content_markdown.match?(/!\[|<img/i)

    ActiveRecord.after_all_transactions_commit { Forum::Post::CopyRemoteImages.defer(self) }
  end

  def deleted? = deleted_at.present?
  def author?(user) = user.present? && user.id == user_id

  # Only moderators can see what a deleted post says. Everyone else sees a placeholder.
  def content_visible_to?(user) = thread.visible_to?(user) && (!deleted? || Forum.moderator?(user))

  # Authors can edit their posts. Moderators can edit anyone's, closed threads included.
  def editable_by?(user)
    (author?(user) || Forum.moderator?(user)) && !deleted? && !thread.deleted? && thread.accepts_edits_from?(user)
  end

  # Authors can delete their replies even in closed threads, and moderators can
  # delete anyone's. Deleting the opening post deletes the thread, so the
  # thread's rule applies to it.
  def deletable_by?(user)
    return thread.deletable_by?(user) if number == 1

    (author?(user) || Forum.moderator?(user)) && !deleted? && !thread.deleted?
  end

  def resolution? = thread.resolution_post_id == id

  private
  def render_content_html
    self.content_html = Forum::Post::RenderMarkdown.(content_markdown)
  end
end
