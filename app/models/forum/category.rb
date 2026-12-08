class Forum::Category < ApplicationRecord
  belongs_to :parent, class_name: "Forum::Category", optional: true
  has_many :subcategories, -> { order(:position, :id) },
    class_name: "Forum::Category", foreign_key: :parent_id, inverse_of: :parent, dependent: :restrict_with_exception
  has_many :threads, class_name: "Forum::Thread", dependent: :restrict_with_exception
  has_many :watches, class_name: "Forum::CategoryWatch", dependent: :delete_all

  scope :top_level, -> { where(parent_id: nil) }
  scope :ordered, -> { order(:position, :id) }

  # Subcategories of a staff-only category are staff-only too.
  scope :public_only, lambda {
    left_joins(:parent).
      where(staff_only: false).
      where("parents_forum_categories.id IS NULL OR parents_forum_categories.staff_only = FALSE")
  }

  scope :visible_to, ->(user) { Forum.moderator?(user) ? all : public_only }

  # The categories where the user can start a thread. Use it together with
  # visible_to.
  scope :accepting_threads_from, lambda { |user|
    next all if Forum.moderator?(user)

    left_joins(:parent).
      where(moderators_only_threads: false).
      where("parents_forum_categories.id IS NULL OR parents_forum_categories.moderators_only_threads = FALSE")
  }

  validates :name, presence: true
  validates :slug, presence: true, format: { with: /\A[a-z0-9-]+\z/ }
  validate :slug_unique_within_parent
  validate :parent_is_top_level

  before_validation do
    self.slug = name.to_s.parameterize if slug.blank?
  end

  def staff_only? = self[:staff_only] || !!parent&.staff_only?
  def public? = !staff_only?

  # Like staff_only, these two settings of a top-level category apply to its
  # subcategories too.
  def moderators_only_threads? = self[:moderators_only_threads] || !!parent&.moderators_only_threads?
  def track_specific? = self[:track_specific] || !!parent&.track_specific?

  # Anyone can reply in a category, but only moderators can start threads in
  # one that is moderators-only, such as Announcements.
  def accepts_threads_from?(user) = !moderators_only_threads? || Forum.moderator?(user)
  def visible_to?(user) = public? || Forum.moderator?(user)

  # The path below /forum/c/, such as "programming/ruby".
  def path_slug = parent ? "#{parent.slug}/#{slug}" : slug

  # Finds a category from "slug" or "parent/slug".
  def self.from_path(path)
    parent_slug, slug = path.to_s.split("/", 2)
    return top_level.find_by(slug: parent_slug) if slug.nil?

    parent = top_level.find_by(slug: parent_slug)
    parent&.subcategories&.find_by(slug:)
  end

  private
  # A unique index treats NULLs as distinct, so the index on parent_id and slug
  # does not stop two top-level categories sharing a slug.
  def slug_unique_within_parent
    scope = self.class.where(parent_id:, slug:)
    scope = scope.where.not(id:) if persisted?
    errors.add(:slug, :taken) if scope.exists?
  end

  def parent_is_top_level
    errors.add(:parent, "must be a top-level category") if parent&.parent_id.present?
  end
end
