# Tells a page that its live props have changed (see Inertia::Page#live). The
# message carries no data, so each page asks its own controller for the props
# again. The stream names are signed by the server, so a browser can only listen
# to the streams a page gave it.
class InertiaChannel < ApplicationCable::Channel
  include InertiaRails::LiveChannel

  private
  def subscribed
    current_user ? super : reject
  end
end
