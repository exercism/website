class SerializeConversationMessages
  include Mandate

  initialize_with :messages, :viewer

  def call = messages.includes(user: :profile).map { |message| SerializeConversationMessage.(message, viewer) }
end
