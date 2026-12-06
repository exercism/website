# The forum bar's search dropdown. It gives a few matching threads for the text
# so far, or, when the last word is the start of a filter such as "#ruby" or
# "track:py", the values that fit it. Anyone can use it, signed out included,
# and what staff-only categories hold is for moderators only, as in the full
# search. Rack::Attack limits the calls by IP address.
class API::Forum::QuickSearchController < API::Forum::BaseController
  LIMIT = 5

  skip_before_action :authenticate_user!
  skip_before_action :ensure_onboarded!
  skip_before_action :rate_limit_for_user!
  before_action :authenticate_user

  def index
    suggestions = ::Forum::Thread::SuggestSearchFilters.(query, user: current_user)
    threads = suggestions.empty? ? ::Forum::Thread::Search.(query, user: current_user, per: LIMIT).to_a : []

    render json: { suggestions:, threads: threads.map { |thread| ::Forum::SerializeQuickSearchThread.(thread) } }
  end

  private
  # A space at the end is kept, because it ends the word being typed.
  def query = params[:q].to_s.lstrip.first(::Forum::Thread::ParseSearchQuery::MAX_LENGTH)
end
