# The user's notifications, at /notifications (pages/Notifications/Index.tsx).
# The page loads each tab and page of the list from API::NotificationsController,
# so the props hold only the list the URL asks for.
class Inertia::Notifications < Inertia::Page
  component "Notifications/Index"
  access :private

  def initialize(user, params)
    super()

    @user = user
    @params = params
  end

  def props
    {
      request: {
        endpoint: helpers.api_notifications_url,
        options: {
          initial_data: AssembleNotificationsList.(user, params)
        },
        query: params.to_h
      },
      links: {
        mark_as_read: helpers.mark_batch_as_read_api_notifications_url,
        mark_all_as_read: helpers.mark_all_as_read_api_notifications_url,
        mark_as_unread: helpers.mark_batch_as_unread_api_notifications_url
      }
    }
  end

  private
  attr_reader :user, :params
end
