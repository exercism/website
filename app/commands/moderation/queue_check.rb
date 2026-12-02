# Called after content is created or edited. Untrusted authors wait for Jev,
# maturing authors are visible straight away, and trusted authors are not checked.
class Moderation::QueueCheck
  include Mandate

  initialize_with :content, edited: false

  def call
    content.update!(moderation_status: :none) if edited && content.moderation_approved?
    return if content.moderation_flagged? || content.moderation_rejected?

    level = content.moderation_author.trust_level
    return if level == :trusted

    content.update!(moderation_status: :checking) if level == :untrusted
    CheckContentJob.perform_later(content)
  end
end
