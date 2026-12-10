module ReactComponents
  module Common
    class ThemeToggleButton < ReactComponent
      initialize_with user: nil

      def to_s
        super("common-theme-toggle-button", data, persistent: true)
      end

      private
      def data
        return {} unless user

        {
          links: {
            update: Exercism::Routes.api_settings_user_preferences_url
          },
          default_theme: user.preferences.theme
        }
      end
    end
  end
end
