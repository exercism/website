# A search's URL holds whatever the visitor typed, so these pages aren't
# cached. Otherwise anyone could fill the cache. Moderators also get results
# from staff-only categories, so the results depend on the viewer.
#
# The URL has one `q`, which holds the words and the filters (see
# Forum::Thread::ParseSearchQuery).
class Forum::SearchController < Forum::BaseController
  def index
    render inertia_page: Inertia::Forum::Search.new(current_user, query: params[:q].to_s.strip, page: params[:page])
  end
end
