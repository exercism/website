# Called after content is created or edited. It sets the content's status from its author.
# Untrusted authors' content is hidden until Jev passes it, maturing authors' content
# stays visible while Jev checks it, and trusted authors' content is not checked.
class Moderation::HandleContent
  include Mandate

  initialize_with :content, edited: false

  def call
    # A moderator is already deciding on this content, or has rejected it.
    return if content.moderation_flagged? || content.moderation_rejected?

    # Jev or the author's trust already decided on this text. Only an edit needs a new decision.
    return if !edited && (content.moderation_checked? || content.moderation_skipped?)

    # Trusted authors are never checked.
    return change_status(:skipped) if author_trust_level == :trusted

    change_status(author_trust_level == :untrusted ? :unchecked_presume_unsafe : :unchecked_presume_safe)
    Moderation::CheckContent.defer(content)
  end

  private
  memoize
  def author_trust_level = content.moderation_author.trust_level

  def change_status(status) = Moderation::SetContentStatus.(content, status, User.system_user)
end
