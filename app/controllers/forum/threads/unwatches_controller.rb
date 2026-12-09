# The page that a forum email's Unwatch link opens
# (pages/Forum/Threads/Unwatches/Show.tsx). It works without signing in,
# because the token in the link says who the email went to (see
# Forum::UnwatchToken). Like the unsubscribe page, opening the link only shows
# the page, and a button makes the change, so a mail scanner that follows the
# link changes nothing. The buttons call the thread's and the category's
# unwatch endpoints in the API.
class Forum::Threads::UnwatchesController < Forum::BaseController
  def show
    render inertia_page: Inertia::Forum::Unwatch.new(current_user, params[:token], thread_id: params[:id])
  end
end
