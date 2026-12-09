class User::UnsubscribeFromEmail
  include Mandate

  initialize_with :user, :key

  def call
    raise InvalidCommunicationPreferenceKeyError unless valid_key?

    user.communication_preferences.update!(key => false)
  end

  private
  def valid_key? = User::CommunicationPreferences.columns_hash[key.to_s]&.type == :boolean
end
