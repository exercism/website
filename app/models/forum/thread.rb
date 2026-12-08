# Inside the Forum namespace, Thread means this class. Use ::Thread for Ruby's.
class Forum::Thread < ApplicationRecord
  PER_PAGE = 30

  # Postgres keeps search_vector up to date for the search (see Forum::Thread::Search).
  # Leaving it out stops every query from loading it.
  self.ignored_columns += %w[search_vector]

  belongs_to :category, class_name: "Forum::Category", counter_cache: :threads_count
  belongs_to :user
  belongs_to :last_post_user, class_name: "User", optional: true
  belongs_to :resolution_post, class_name: "Forum::Post", optional: true
  belongs_to :track, optional: true
  belongs_to :exercise, optional: true

  has_many :posts, -> { order(:number) }, class_name: "Forum::Post", inverse_of: :thread, dependent: :destroy
  has_one :first_post, -> { where(number: 1) }, class_name: "Forum::Post", inverse_of: :thread, dependent: nil
  has_many :readings, class_name: "Forum::ThreadReading", dependent: :destroy
  has_many :watches, class_name: "Forum::ThreadWatch", dependent: :delete_all
  has_many :anonymous_views, class_name: "Forum::ThreadAnonymousView", dependent: :delete_all

  scope :public_only, -> { where(category_id: Forum::Category.public_only.select(:id)) }
  # What the user can read: moderators see everything, and everyone else sees
  # the threads that haven't been deleted, in the categories they can see.
  scope :visible_to, lambda { |user|
    next all if Forum.moderator?(user)

    where(category_id: Forum::Category.visible_to(user).select(:id)).not_deleted
  }
  # A deleted thread is in no list, for anyone.
  scope :not_deleted, -> { where(deleted_at: nil) }
  scope :latest_first, -> { order(Arel.sql("pinned_at DESC NULLS LAST, last_posted_at DESC, id DESC")) }
  scope :top_first, -> { order(likes_count: :desc, posts_count: :desc, id: :desc) }
  scope :resolved, -> { where.not(resolution_post_id: nil) }
  scope :unresolved, -> { where(resolution_post_id: nil) }

  validates :title, presence: true, length: { minimum: 5, maximum: 255 }
  validate :exercise_belongs_to_track

  before_validation do
    self.slug = title.to_s.parameterize.first(100).presence || "thread" if title_changed? || slug.blank?
    self.last_posted_at ||= Time.current
  end

  def resolved? = resolution_post_id.present?
  def pinned? = pinned_at.present?
  def closed? = closed_at.present?
  def deleted? = deleted_at.present?

  # A deleted thread is a 404 for everyone but moderators, its author included.
  def visible_to?(user) = category.visible_to?(user) && (!deleted? || Forum.moderator?(user))

  # Once a thread is closed, only moderators can edit posts in it or reply to it.
  def accepts_edits_from?(user) = !closed? || Forum.moderator?(user)

  # As on Discourse, authors can delete their thread until someone else replies.
  # Moderators can delete any thread.
  def deletable_by?(user)
    return false if user.nil? || deleted?

    Forum.moderator?(user) || (user.id == user_id && !replied_to_by_others?)
  end

  def replied_to_by_others? = posts.not_deleted.where.not(user_id:).exists?

  def resolution_markable_by?(user)
    return false if user.nil? || deleted?

    user.id == user_id || Forum.moderator?(user)
  end

  def new_for_user?(reading)
    reading.nil? && created_at > Forum::NEW_THREAD_PERIOD.ago
  end

  # Post numbers are never reused, so this can be higher than posts_count,
  # which counts the posts that haven't been deleted.
  def last_post_number = Forum::Post.where(thread_id: id).maximum(:number).to_i

  private
  # A thread about an exercise is also about that exercise's track.
  def exercise_belongs_to_track
    return if exercise.nil? || exercise.track_id == track_id

    errors.add(:exercise, "must belong to the thread's track")
  end
end
