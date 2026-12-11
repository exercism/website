# The counts in the thread list's "Filter" dropdown. The dropdown asks for them
# when it opens, so the list's own load doesn't pay for them. `list` is the list's
# URL, such as /forum/programming/ruby?status=solved, and the counts apply its
# category, track, exercise, locale and other filters.
class API::Forum::ThreadFilterCountsController < API::Forum::BaseController
  skip_before_action :ensure_onboarded!

  def show
    uri = URI.parse(string_param(:list).to_s)
    query = list_query(uri)
    list = resolve_list(uri.path)
    return render_404(:forum_list_not_found) if list == :missing

    render json: ::Forum::Thread::CountFilterChoices.(
      current_user,
      category: list&.category, track: list&.track, exercise: list&.exercise, locale: list&.locale,
      mine: query["mine"].to_s.split(",").uniq & ::Forum::Thread::Filter::MINE,
      status: query["status"].presence_in(::Forum::Thread::Filter::STATUSES),
      filter: query["filter"].presence_in(::Forum::Thread::Filter::PERSONAL_FILTERS)
    )
  rescue URI::InvalidURIError, Rack::QueryParser::QueryLimitError
    render_404(:forum_list_not_found)
  end

  private
  # A choice given twice, or with bytes that aren't UTF-8, is left out.
  def list_query(uri)
    Rack::Utils.parse_query(uri.query).select { |_key, value| value.is_a?(String) && value.valid_encoding? }
  end

  # nil for the list of all threads. A list in another locale, such as
  # /de/forum/programming, counts the same threads as the English one.
  def resolve_list(path)
    english_path = Locale::SwapInPath.(path, I18n.default_locale)
    segments = english_path.delete_prefix("/forum").split("/").compact_blank
    return nil if segments.empty?

    list = ::Forum::ResolveListPath.(segments)
    list&.category&.visible_to?(current_user) ? list : :missing
  end
end
