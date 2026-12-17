module ReactComponents
  module Settings
    class CommunicationPreferencesForm < ReactComponent
      # notice and alert are a message from the page, such as the unsubscribe
      # page's, which the form shows as a toast.
      initialize_with notice: nil, alert: nil

      def to_s
        super("settings-communication-preferences-form", {
          preferences: SerializeCommunicationPreferences.(current_user),
          links: {
            update: Exercism::Routes.api_settings_communication_preferences_url
          },
          notice:,
          alert:
        }.compact)
      end
    end
  end
end
