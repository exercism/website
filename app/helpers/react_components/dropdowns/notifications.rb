module ReactComponents
  module Dropdowns
    class Notifications < ReactComponent
      initialize_with :unread_count

      def to_s
        super(
          "dropdowns-notifications",
          {
            default_unread_count: unread_count,
            endpoint: Exercism::Routes.api_notifications_url(for_header: true)
          },
          persistent: true
        )
      end
    end
  end
end
