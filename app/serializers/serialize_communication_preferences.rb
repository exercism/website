class SerializeCommunicationPreferences
  include Mandate

  initialize_with :preferences

  def call
    {
      mentor: serialize(User::CommunicationPreferences.mentor_keys),
      student: serialize(User::CommunicationPreferences.student_keys),
      achievements: serialize(User::CommunicationPreferences.achievement_keys),
      misc: serialize(User::CommunicationPreferences.misc_keys)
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
