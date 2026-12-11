class Mentor::DiscussionPost < ApplicationRecord
  include Moderatable

  self.moderation_label_key = :mentoring_post
  self.moderation_type = :mentoring_post

  belongs_to :discussion, counter_cache: :num_posts

  belongs_to :author, # rubocop:disable Rails/InverseOf
    class_name: "User",
    foreign_key: "user_id"

  belongs_to :iteration

  has_one :solution, through: :iteration

  validates :content_markdown, presence: true

  has_markdown_field :content, strip_h1: false, lower_heading_levels_by: 2, autolink: true

  before_create do
    self.uuid = SecureRandom.compact_uuid
  end

  def by_student?
    discussion.student == author
  end

  def moderation_context
    recipient = by_student? ? discussion.mentor : discussion.student
    I18n.t("moderation.contexts.mentoring_post", recipient: recipient.handle, track: discussion.track_title,
      exercise: discussion.exercise_title)
  end

  def moderation_replying_to = previous_post&.content_markdown
  def moderation_thread_title = "Mentoring on #{discussion.track_title}: #{discussion.exercise_title}"

  def to_param = uuid

  delegate :idx, to: :iteration, prefix: true

  private
  def previous_post = discussion.posts.where(id: ...id).reorder(id: :desc).first
end
