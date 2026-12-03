# Flags a piece of content and records why, so a moderator can decide.
# What happens depends on the author's moderation_flag_outcome.
class Moderation::FlagContent
  include Mandate

  initialize_with :content, source: :system, reason: nil, reporter: nil, flagged_question: nil

  def call
    return unless content.open_to_flagging?

    case author.moderation_flag_outcome
    when :flag_content then flag_content!
    when :review_only then create_item!
    when :purgatory then report? ? flag_user!(text: content.moderation_text) : flag_content_and_user!
    end
  end

  private
  def flag_content!
    ActiveRecord::Base.transaction do
      Moderation::SetContentStatus.(content, :flagged, reporter || User.system_user, reason:)
      create_item!
    end
  end

  def flag_content_and_user!
    flag_content!
    flag_user!
  end

  def create_item! = Moderation::CreateItem.(content, author, source, reason:, reporter:, flagged_question:)

  def flag_user!(**options) = Moderation::FlagUser.(author, source:, reason:, reporter:, flagged_question:, **options)

  def report? = source.to_s == "report"

  memoize
  def author = content.moderation_author
end
