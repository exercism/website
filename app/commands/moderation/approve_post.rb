# A moderator approves a flagged post. If it was the only reason its author is in purgatory,
# the author goes back to normal too.
class Moderation::ApprovePost
  include Mandate

  initialize_with :record, :actor, reason: nil

  def call
    Moderation::UpdateContentStatus.(record, :approved, actor:, reason:)
    Moderation::ReleaseAuthorFromPurgatory.(record, actor)
  end
end
