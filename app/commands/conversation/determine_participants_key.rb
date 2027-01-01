class Conversation::DetermineParticipantsKey
  include Mandate

  initialize_with :people

  # Hash the ids, so a large group's key still fits in the unique index.
  def call = Digest::SHA256.hexdigest(ids.join(","))

  private
  def ids = people.map { |person| person.is_a?(User) ? person.id : person }.uniq.sort
end
