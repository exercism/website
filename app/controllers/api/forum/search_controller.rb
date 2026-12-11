# Full-text search of the forum for the automation. It finds the same things as
# the search page (only the categories the user can see), reads `q` the same
# way (filters such as `track:ruby`, `locale:pt-BR` and `status:unresolved`
# work), and gives
# each result as the post that best matched, in the shape of the posts feed.
#
# `after` and `before` are dates (YYYY-MM-DD). The search starts at the beginning of
# `after` and stops at the beginning of `before`.
class API::Forum::SearchController < API::Forum::BaseController
  MAX_PER_PAGE = 50

  skip_before_action :ensure_onboarded!
  before_action :use_dates!
  before_action :use_category!
  before_action :use_track!
  before_action :use_locale!

  def index
    render json: SerializePaginatedCollection.(threads, data: ::Forum::SerializeFeedPosts.(match_posts, current_user))
  end

  private
  def use_dates!
    @after = ::Forum::Thread::ParseSearchDate.(params[:after])
    @before = ::Forum::Thread::ParseSearchDate.(params[:before])
    render_400(:forum_invalid_date) if (params[:after].present? && @after.nil?) || (params[:before].present? && @before.nil?)
  end

  def use_category!
    return if params[:category].blank?

    @category = ::Forum::Category.from_path(string_param(:category))
    render_404(:forum_category_not_found) unless @category&.visible_to?(current_user)
  end

  def use_track!
    return if params[:track].blank?

    @track = ::Track.active.find_by(slug: string_param(:track))
    render_404(:track_not_found) unless @track
  end

  def use_locale!
    return if params[:locale].blank?

    @locale = string_param(:locale).presence_in(::Forum::THREAD_LOCALES)
    render_400(:forum_invalid_locale) unless @locale
  end

  memoize
  def threads
    ::Forum::Thread::Search.(
      query, category: @category, track: @track, locale: @locale, user: current_user, after: @after, before: @before,
      page: number_param(:page), per: per_page
    )
  end

  # One post for each result thread, in the order of the results.
  memoize
  def match_posts
    matches = ::Forum::Thread::RetrieveSearchMatches.(threads.map(&:id), query, after: @after, before: @before, user: current_user)
    posts = threads.filter_map { |thread| matches[thread.id] }
    ActiveRecord::Associations::Preloader.new(
      records: posts, associations: [{ thread: %i[track exercise] }, { reply_to_post: :user }, { user: :profile }]
    ).()
    posts
  end

  def query = string_param(:q).to_s.strip
  def per_page = (number_param(:per_page) || MAX_PER_PAGE).clamp(1, MAX_PER_PAGE)
end
