class NotificationsController < ApplicationController
  def index
    render inertia_page: Inertia::Notifications.new(current_user, params.permit(*AssembleNotificationsList.keys))
  end
end
