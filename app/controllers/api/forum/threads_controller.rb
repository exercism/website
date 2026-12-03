class API::Forum::ThreadsController < API::Forum::BaseController
  rate_limit_for_user :forum_threads, max: 5, within: 10.minutes, only: :create
  rate_limit_for_user :forum_deletes, max: 10, within: 1.minute, only: :destroy
  before_action -> { use_thread!(params[:id]) }, only: %i[update destroy]
  before_action :ensure_moderator!, only: :update

  # Raised when a slug or an id in the request names nothing.
  class UnknownKey < StandardError
    attr_reader :type

    def initialize(type)
      @type = type
      super(type.to_s)
    end
  end
  rescue_from(UnknownKey) { |error| render_404(error.type) }

  def create
    category = ::Forum::Category.visible_to(current_user).find_by(id: params[:category_id])
    return render_404(:forum_category_not_found) if category.nil?

    track = find_track(params[:track_slug])
    thread = ::Forum::Thread::Create.(
      current_user, category, params[:title], params[:content_markdown],
      track:, exercise: find_exercise(track, params[:exercise_slug])
    )

    render json: { thread: ::Forum::SerializeThread.(thread) }, status: :created
  end

  # Moderators sort threads with this: they change a thread's category, track
  # and exercise. Only the keys in the request change, and a null track_slug
  # clears the track.
  def update
    ::Forum::Thread::Update.(@thread, **changes)
    render json: { thread: ::Forum::SerializeThread.(@thread.reload) }
  end

  def destroy = delete_thread!(@thread)

  private
  def ensure_moderator!
    render_403(:forum_moderator_required) unless ::Forum.moderator?(current_user)
  end

  def changes
    {}.tap do |changes|
      changes[:category] = find_category if params.key?(:category_id)
      changes[:track] = find_track(params[:track_slug]) if params.key?(:track_slug)
      if params.key?(:exercise_slug)
        track = changes.key?(:track) ? changes[:track] : @thread.track
        changes[:exercise] = find_exercise(track, params[:exercise_slug])
      end
    end
  end

  def find_category = ::Forum::Category.find_by(id: params[:category_id]) || raise(UnknownKey, :forum_category_not_found)

  # A blank slug means no track.
  def find_track(slug)
    return nil if slug.blank?

    ::Track.find_by(slug:) || raise(UnknownKey, :track_not_found)
  end

  def find_exercise(track, slug)
    return nil if slug.blank?

    track&.exercises&.find_by(slug:) || raise(UnknownKey, :exercise_not_found)
  end
end
