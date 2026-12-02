# An untrusted author goes into purgatory. For anyone else, only the content is held.
class Moderation::ApplyFlag
  include Mandate

  initialize_with :author, :content, :reason

  def call
    return if author.moderation_approved? || author.disabled?

    if author.untrusted?
      User::SetModerationStatus.(author, :purgatory, User.find(User::SYSTEM_USER_ID), reason: "Flagged by Jev: #{reason}")
    elsif content.respond_to?(:hold!)
      content.hold!
    end
  end
end
