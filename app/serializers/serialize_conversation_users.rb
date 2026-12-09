class SerializeConversationUsers
  include Mandate

  initialize_with :users

  def call = users.map { |user| SerializeConversationUser.(user) }
end
