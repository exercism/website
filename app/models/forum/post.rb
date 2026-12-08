class Forum::Post < ApplicationRecord
  include Moderatable

  PER_PAGE = 20
  MAX_LENGTH = 100_000

  self.moderation_label = "Forum post"
  # A flagged post is hidden from everyone, moderators included, until a moderator
  # decides on /moderation/review/posts.
  self.hide_on_report = true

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
  # The posts that count as the thread's content: not deleted, and not being checked
  # by a moderator.
  scope :shown, -> { not_deleted.where.not(moderation_status: :flagged) }

  # The posts in the threads the user can see (see Forum::Thread.visible_to).
  # Deleted posts are included, and Forum::SerializePost turns them into
  # placeholders for everyone but moderators. Posts being checked are included
  # too, and are placeholders for everyone. This replaces the scope from Moderatable.
  scope :visible_to, ->(user) { where(thread_id: Forum::Thread.visible_to(user).select(:id)) }

  validates :content_markdown, presence: true, length: { maximum: MAX_LENGTH }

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
  # Someone flagged the post, and a moderator hasn't decided yet.
  def being_checked? = moderation_flagged?
  def author?(user) = user.present? && user.id == user_id

  # Only moderators can see what a deleted post says. Everyone else sees a placeholder.
  # Nobody sees a post being checked in the forum. Moderators read it on the moderation pages.
  def content_visible_to?(user) = thread.visible_to?(user) && !being_checked? && (!deleted? || Forum.moderator?(user))

  # Authors can edit their posts. Moderators can edit anyone's, closed threads included.
  def editable_by?(user)
    (author?(user) || Forum.moderator?(user)) && !deleted? && !being_checked? && !thread.deleted? && thread.accepts_edits_from?(user)
  end

  # Authors can delete their replies even in closed threads, and moderators can
  # delete anyone's. Deleting the opening post deletes the thread, so the
  # thread's rule applies to it.
  def deletable_by?(user)
    return thread.deletable_by?(user) if number == 1

    (author?(user) || Forum.moderator?(user)) && !deleted? && !thread.deleted?
  end

  def resolution? = thread.resolution_post_id == id

  def moderation_author = user
  def moderation_type = number == 1 ? :forum_thread : :forum_reply
  def moderation_url = Exercism::Routes.forum_thread_post_url(thread.slug, thread, number)
  def moderation_thread_title = thread.title
  def moderation_context = "Forum post in \"#{thread.title}\""
  def moderation_replying_to = reply_to_post&.content_markdown

  # Hiding or showing a post can change the thread's last poster. A moderator
  # rejecting a post deletes it.
  def moderation_status_changed!
    return Forum::Post::Delete.(self) if moderation_rejected?

    Forum::Thread::UpdateLastPost.(thread)
  end

  private
  def render_content_html
    self.content_html = Forum::Post::RenderMarkdown.(content_markdown)
  end
end
