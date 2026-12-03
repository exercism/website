# Called after content is created or edited. Untrusted authors wait for Jev,
# maturing authors are visible straight away, and trusted authors are not checked.
class Moderation::QueueCheck
  include Mandate

  initialize_with :content, edited: false

  def call
    # A moderator approved the old text, so the edited text needs checking again.
    change_status(:none) if edited && content.moderation_approved?

    # A moderator is already deciding on this content, or has rejected it.
    return if content.moderation_flagged? || content.moderation_rejected?

    # Trusted authors are never checked.
    return if author_trust_level == :trusted

    # Untrusted authors' content stays hidden until Jev passes it.
    # Maturing authors' content stays visible while Jev checks it.
    change_status(:checking) if author_trust_level == :untrusted
    Moderation::CheckContent.defer(content)
  end

  private
  memoize
  def author_trust_level = content.moderation_author.trust_level

  def change_status(status) = Moderation::SetContentStatus.(content, status, nil)
end
