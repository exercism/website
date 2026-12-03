class Moderation::ApproveUser
  include Mandate

  initialize_with :user, :actor, reason: nil

  def call
    User::SetModerationStatus.(user, :approved, actor, reason:)

    flagged_content.each { |content| Moderation::SetContentStatus.(content, :approved, actor) }
  end

  private
  def flagged_content
    Moderation.content_classes.flat_map do |klass|
      klass.where(klass.moderation_author_column => user.id, moderation_status: :flagged).to_a
    end
  end
end
