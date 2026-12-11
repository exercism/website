class Solution::Comment < ApplicationRecord
  include Moderatable

  self.moderation_label_key = :solution_comment
  self.moderation_type = :solution_comment

  belongs_to :solution, counter_cache: :num_comments
  belongs_to :author, class_name: "User", foreign_key: :user_id, inverse_of: :solution_comments

  validates :content_markdown, presence: true
  has_markdown_field :content, strip_h1: false, lower_heading_levels_by: 2

  before_create do
    self.uuid = SecureRandom.uuid
  end

  def to_param = uuid
  def moderation_url = Exercism::Routes.published_solution_url(solution)

  def moderation_thread_title = "#{solution.user.handle}'s solution to #{solution.track.title}: #{solution.exercise.title}"

  def moderation_context
    I18n.t("moderation.contexts.solution_comment", owner: solution.user.handle, track: solution.track.title,
      exercise: solution.exercise.title)
  end
end
