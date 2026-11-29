# Inside the Forum namespace, Thread means this class. Use ::Thread for Ruby's.
class Forum::Thread < ApplicationRecord
  PER_PAGE = 30

  belongs_to :category, class_name: "Forum::Category", counter_cache: :threads_count
  belongs_to :user
  belongs_to :last_post_user, class_name: "User", optional: true
  belongs_to :solution_post, class_name: "Forum::Post", optional: true

  has_many :posts, -> { order(:number) }, class_name: "Forum::Post", inverse_of: :thread, dependent: :destroy
  has_one :first_post, -> { where(number: 1) }, class_name: "Forum::Post", inverse_of: :thread, dependent: nil
  has_many :thread_tags, class_name: "Forum::ThreadTag", dependent: :destroy
  has_many :tags, -> { order(:name) }, through: :thread_tags
  has_many :readings, class_name: "Forum::ThreadReading", dependent: :destroy
  has_many :anonymous_views, class_name: "Forum::ThreadAnonymousView", dependent: :delete_all

  scope :public_only, -> { where(category_id: Forum::Category.public_only.select(:id)) }
  scope :latest_first, -> { order(Arel.sql("pinned_at IS NULL, pinned_at DESC, last_posted_at DESC, id DESC")) }
  scope :top_first, -> { order(likes_count: :desc, posts_count: :desc, id: :desc) }
  scope :solved, -> { where.not(solution_post_id: nil) }
  scope :unsolved, -> { where(solution_post_id: nil) }

  validates :title, presence: true, length: { minimum: 5, maximum: 255 }

  before_validation do
    self.slug = title.to_s.parameterize.first(100).presence || "thread" if title_changed? || slug.blank?
    self.last_posted_at ||= Time.current
  end

  def solved? = solution_post_id.present?
  def pinned? = pinned_at.present?
  def closed? = closed_at.present?

  delegate :visible_to?, to: :category

  # Once a thread is closed, only staff can edit their posts in it.
  def accepts_edits_from?(user) = !closed? || Forum.staff?(user)

  def solution_markable_by?(user)
    return false if user.nil?

    user.id == user_id || Forum.staff?(user)
  end

  def new_for_user?(reading)
    reading.nil? && created_at > Forum::NEW_THREAD_PERIOD.ago
  end

  def unread_count_for(reading)
    return 0 if reading.nil?

    [posts_count - reading.last_read_post_number, 0].max
  end

  def page_for_post_number(post_number, per:)
    ((post_number.to_i.clamp(1, [posts_count, 1].max) - 1) / per) + 1
  end
end
