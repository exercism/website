class SerializeCommunicationPreferences
  include Mandate

  initialize_with :user

  def call
    {
      mentor: serialize(User::CommunicationPreferences.mentor_keys),
      student: serialize(User::CommunicationPreferences.student_keys),
      # Before the forum opens (see Forum.available_to?), its emails go only to
      # admins, so nobody else sees its section.
      forum: ::Forum.available_to?(user) ? serialize(User::CommunicationPreferences.forum_keys) : [],
      achievements: serialize(User::CommunicationPreferences.achievement_keys),
      misc: serialize(User::CommunicationPreferences.misc_keys)
    }
  end

  private
  def preferences = user.communication_preferences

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
