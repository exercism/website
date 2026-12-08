module Moderation
  # The models that hold text people write and that moderators can decide on.
  CONTENT_TYPES = %w[Mentor::DiscussionPost Solution::Comment Mentor::Request Forum::Post].freeze

  def self.content_classes = CONTENT_TYPES.map(&:constantize)
end
