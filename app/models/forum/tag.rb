class Forum::Tag < ApplicationRecord
  has_many :thread_tags, class_name: "Forum::ThreadTag", dependent: :destroy
  has_many :threads, through: :thread_tags

  scope :most_used, -> { where("threads_count > 0").order(threads_count: :desc, name: :asc) }

  # Names are normalised to lower case, and the unique index on name keeps
  # them unique. A uniqueness validation here would stop create_or_find_by!
  # from finding the existing tag.
  validates :name, presence: true,
    format: { with: /\A[a-z0-9][a-z0-9+#.-]*\z/ }, length: { maximum: 40 }

  def self.normalize_name(name) = name.to_s.strip.downcase.gsub(/\s+/, "-")
end
