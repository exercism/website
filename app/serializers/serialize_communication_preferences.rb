class SerializeCommunicationPreferences
  include Mandate

  initialize_with :preferences

  def call
    {
      mentoring: serialize(User::CommunicationPreferences.mentoring_keys),
      # Before the forum opens (see Forum.available_to?), its emails go only to
      # admins, so nobody else sees its section.
      forum: ::Forum.available_to?(preferences.user) ? serialize(User::CommunicationPreferences.forum_keys) : [],
      product: serialize(User::CommunicationPreferences.product_keys)
    }
  end

  private
  def serialize(keys)
    keys.map do |key|
      {
        key:,
        value: preferences.send(key),
        label: I18n.t("communication_preferences.#{key}")
      }
    end
  end
end
