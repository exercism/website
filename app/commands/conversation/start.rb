class Conversation::Start
  include Mandate

  initialize_with :user, :recipients, :content_markdown

  def call
    raise ConversationNotAllowedError if others.empty?
    raise ConversationNotAllowedError unless Conversation.may_start?(user, others)

    Conversation.transaction do
      add_participants!
      Conversation::Message::Create.(conversation, user, content_markdown)
    end
    conversation
  end

  private
  def add_participants!
    return unless conversation.previously_new_record?

    people.each { |person| conversation.participants.create!(user: person) }
  end

  memoize
  def conversation = Conversation.create_or_find_by!(participants_key: Conversation::DetermineParticipantsKey.(people))

  memoize
  def others = recipients.uniq.reject { |recipient| recipient.id == user.id }

  def people = [user, *others]
end
