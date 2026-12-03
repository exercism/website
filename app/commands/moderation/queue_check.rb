# Called after content is created or edited. Untrusted authors wait for Jev,
# maturing authors are visible straight away, and trusted authors are not checked.
class Moderation::QueueCheck
  include Mandate

  initialize_with :content, edited: false

  def call
    change_status(:none) if edited && content.moderation_approved?
    return if content.moderation_flagged? || content.moderation_rejected?

    level = content.moderation_author.trust_level
    return if level == :trusted

    change_status(:checking) if level == :untrusted
    Moderation::CheckContent.defer(content)
  end

  private
  def change_status(status) = Moderation::SetContentStatus.(content, status, nil)
end
