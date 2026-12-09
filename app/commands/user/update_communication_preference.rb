class User::UpdateCommunicationPreference
  include Mandate

  initialize_with :user, :key, :value

  def call
    raise InvalidCommunicationPreferenceKeyError unless valid_key?

    user.communication_preferences.update!(key => value)
  end

  private
  def valid_key? = User::CommunicationPreferences.columns_hash[key.to_s]&.type == :boolean
end
