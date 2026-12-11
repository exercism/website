class SerializeConversationMessages
  include Mandate

  initialize_with :messages, :viewer

  def call
    ActiveRecord::Associations::Preloader.new(records: messages.to_a, associations: { user: :profile }).()
    messages.map { |message| SerializeConversationMessage.(message, viewer) }
  end
end
