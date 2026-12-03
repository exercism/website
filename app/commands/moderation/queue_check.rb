# Called after content is created or edited. Untrusted authors wait for Jev,
# maturing authors are visible straight away, and trusted authors are not checked.
class Moderation::QueueCheck
  include Mandate

  initialize_with :content, edited: false

  def call
    change_status(:none) if edited && content.moderation_approved?
    return if content.moderation_flagged? || content.moderation_rejected?

    return if trust_level == :trusted

    change_status(:checking) if trust_level == :untrusted
    Moderation::CheckContent.defer(content)
  end

  private
  # Working out the trust level runs several queries, so it is done once.
  memoize
  def trust_level = content.moderation_author.trust_level

  def change_status(status) = Moderation::SetContentStatus.(content, status, nil)
end
