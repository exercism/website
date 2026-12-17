class API::Forum::ThreadsController < API::Forum::BaseController
  rate_limit_for_user :forum_threads, max: 5, within: 10.minutes, only: :create
  rate_limit_for_user :forum_deletes, max: 10, within: 1.minute, only: :destroy
  skip_before_action :ensure_onboarded!, only: %i[index show]
  before_action -> { use_thread!(params[:id]) }, only: %i[show update destroy]
  before_action :ensure_moderator!, only: :update

  MAX_PER_PAGE = 100
  FLAGS = { true => true, false => false, "true" => true, "false" => false }.freeze

  # Raised when a slug or an id in the request names nothing.
  class UnknownKey < StandardError
    attr_reader :type

    def initialize(type)
      @type = type
      super(type.to_s)
    end
  end
  rescue_from(UnknownKey) { |error| render_404(error.type) }

  # Raised when `locked` or `pinned` is neither true nor false.
  class InvalidFlag < StandardError; end
  rescue_from(InvalidFlag) { render_400(:forum_invalid_flag) }

  # Raised when `locale` isn't one of Forum::THREAD_LOCALES.
  class InvalidLocale < StandardError; end
  rescue_from(InvalidLocale) { render_400(:forum_invalid_locale) }

  # Every thread the user can see, or every thread in a category (`category` is
  # a key such as `support_translation` or a path such as `support/translation`),
  # for the automation to read them all. `locale` narrows them to one
  # Translation language. They are sorted by their latest post, newest first,
  # or oldest first with `order=oldest`. Paging oldest first never misses a
  # thread, because a thread with a new post moves to the end.
  def index
    category = find_listed_category
    return render_404(:forum_category_not_found) if params[:category].present? && category.nil?

    threads = ::Forum::Thread::Filter.(category:, locale: find_locale, user: current_user).
      includes(:track, :exercise, :first_post_status, :resolution_marked_by, resolution_post: { user: :profile }).
      order(last_posted_at: index_direction, id: index_direction).
      page(number_param(:page)).per(per_page)
    authors = ::Forum::Thread::RetrieveParticipants.(threads).transform_values { |user| ::Forum::SerializeAuthor.(user) }

    render json: SerializePaginatedCollection.(
      threads, data: threads.map { |thread| ::Forum::SerializeThread.(thread, authors:) }
    ).transform_keys { |key| key == :results ? :threads : key }
  end

  # A thread with a page of its posts (`page`, and `per_page` up to 100), for
  # the automation to read a whole thread. Posts are in the same shape as the
  # posts feed, so each one has its thread too.
  def show
    posts = ::Forum::Post::RetrieveForThread.(@thread, user: current_user, page: number_param(:page), per: per_page)

    render json: {
      thread: ::Forum::SerializeThread.(@thread),
      **SerializePaginatedCollection.(posts, serializer: ::Forum::SerializeFeedPosts, serializer_args: [current_user]).
        transform_keys { |key| key == :results ? :posts : key }
    }
  end

  def create
    category = ::Forum::Category.find_by(key: params[:category_id])
    return render_404(:forum_category_not_found) unless category&.visible_to?(current_user)

    track = find_track(params[:track_slug])
    thread = ::Forum::Thread::Create.(
      current_user, category, string_param(:title), string_param(:content_markdown),
      track:, exercise: find_exercise(track, params[:exercise_slug]), locale: find_locale
    )

    render json: { thread: ::Forum::SerializeThread.(thread) }, status: :created
  end

  # Moderators sort and look after threads with this: they change a thread's
  # category, track and exercise or locale, and lock, unlock, pin and unpin it
  # (`locked` and `pinned` are true or false). Only the keys in the request
  # change, and a null track_slug or locale clears it.
  def update
    ::Forum::Thread::Update.(@thread, **changes)
    render json: { thread: ::Forum::SerializeThread.(@thread.reload) }
  end

  # Moderators can delete any thread, and authors can delete theirs until
  # someone else replies. The thread comes back as it was, so the client can take the user
  # to its category.
  def destroy
    unless @thread.deletable_by?(current_user)
      return render_403(@thread.user_id == current_user.id ? :forum_thread_has_replies : :forum_thread_not_deletable)
    end

    thread = ::Forum::SerializeThread.(@thread)
    ::Forum::Thread::Delete.(@thread, actor: current_user, check_deletable: true)
    render json: { thread: }
  rescue ::Forum::ThreadNotDeletableError
    render_403(:forum_thread_has_replies)
  end

  private
  def per_page = (number_param(:per_page) || MAX_PER_PAGE).clamp(1, MAX_PER_PAGE)
  def index_direction = string_param(:order) == "oldest" ? :asc : :desc

  def find_listed_category
    return nil if params[:category].blank?

    key = string_param(:category)
    category = ::Forum::Category.find_by(key:) || ::Forum::Category.from_path(key)
    category&.visible_to?(current_user) ? category : nil
  end

  def changes
    {}.tap do |changes|
      %i[locked pinned].each { |flag| changes[flag] = boolean_param(flag) if params.key?(flag) }
      changes[:category] = find_category if params.key?(:category_id)
      changes[:track] = find_track(params[:track_slug]) if params.key?(:track_slug)
      changes[:locale] = find_locale if params.key?(:locale)
      if params.key?(:exercise_slug)
        track = changes.key?(:track) ? changes[:track] : @thread.track
        changes[:exercise] = find_exercise(track, params[:exercise_slug])
      end
    end
  end

  def boolean_param(key)
    FLAGS.fetch(params[key]) { raise InvalidFlag }
  end

  def find_category
    category = ::Forum::Category.find_by(key: params[:category_id])
    category&.visible_to?(current_user) ? category : raise(UnknownKey, :forum_category_not_found)
  end

  # A blank slug means no track.
  def find_track(slug)
    return nil if slug.blank?

    ::Track.active.find_by(slug:) || raise(UnknownKey, :track_not_found)
  end

  # A blank locale means no locale.
  def find_locale
    locale = string_param(:locale)
    return nil if locale.blank?

    locale.presence_in(::Forum::THREAD_LOCALES) || raise(InvalidLocale)
  end

  def find_exercise(track, slug)
    return nil if slug.blank?

    track&.exercises&.find_by(slug:) || raise(UnknownKey, :exercise_not_found)
  end
end
