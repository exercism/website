# A moderator approves a user and everything of theirs that is flagged.
# The records are approved first, so their reports are dismissed before the user's other items are resolved.
class Moderation::ApproveUser
  include Mandate

  initialize_with :user, :actor, reason: nil

  def call
    approve_flagged_records!
    approve_user!
  end

  private
  def approve_flagged_records!
    flagged_records.each { |record| Moderation::UpdateContentStatus.(record, :approved, actor:) }
  end

  def approve_user! = Moderation::UpdateUserStatus.(user, :approved, actor, reason:)

  def flagged_records
    Moderation.content_classes.flat_map do |klass|
      klass.where(klass.moderation_author_column => user.id, moderation_status: :flagged).to_a
    end
  end
end
