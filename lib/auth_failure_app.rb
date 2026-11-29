# Warden runs this app outside our controllers when an HTML page needs a
# signed-in user and the request has none. It deletes the presence cookie
# first, as ApplicationController#set_user_id_cookie does, so a visitor with
# a dead session stops looking signed in to the forum's front-end and caches.
class AuthFailureApp < Devise::FailureApp
  def respond
    # ActionDispatch::Cookies writes the jar on the way out, and it works out
    # the domain for :all from the request's host.
    name = ApplicationController::USER_ID_COOKIE
    request.cookie_jar.delete(name, domain: :all) if request.cookies.key?(name.to_s)

    super
  end
end
