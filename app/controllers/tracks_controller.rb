class TracksController < ApplicationController
  before_action :use_track, except: :index
  skip_before_action :authenticate_user!, only: %i[index show about]

  before_action :cache_public_action!, only: %i[about]
  before_action :cache_public_page!, only: %i[index show]

  def index
    etag = [Track.num_active]
    etag << current_user.user_tracks.order(updated_at: :desc).pick(:updated_at) if current_user

    return unless stale?(etag:)

    @tracks = Track::Search.(
      criteria: params[:criteria],
      tags: params[:tags],
      status: search_status,
      user: current_user
    )

    @num_tracks = Track.num_active

    # TODO: (Optional) Change this to only select the fields needed for an icon
    @track_icon_urls = Track.active.order(Arel.sql("RANDOM()")).limit(8).map(&:icon_url)
  end

  def about
    return redirect_to action: :show if @user_track.external?
    return unless stale?(etag: @track)

    setup_about
  end

  def show
    if @user_track.external?
      return unless stale?(etag: @track)

      setup_about
      return render "tracks/about"
    end

    # TODO: (Optional) Move this into a method somewhere else and add tests
    data = @user_track.solutions.
      where('completed_at > ?', Time.current.beginning_of_week - 8.weeks).
      # Weeks start on Sunday, and days before the year's first Sunday are week 0.
      group(Arel.sql("FLOOR((EXTRACT(DOY FROM completed_at) + 6 - EXTRACT(DOW FROM completed_at)) / 7)::int")).count
    current_week = Date.current.cweek
    @last_8_weeks_counts = ((current_week - 8)...current_week).to_a.map { |w| (w % 53) + 1 }.map { |w| data.fetch(w, 0) }

    @recent_solutions = UserTrack::RetrieveRecentlyActiveSolutions.(@user_track)
    @updates = SiteUpdate.published.for_track(@track).sorted.limit(10).includes(:author)
    @forum_threads = Discourse::RetrieveThreads.(track: @track, count: 3)
    @docs = Document.where(track_id: @track.id)
  end

  def join
    UserTrack::Create.(current_user, @track)
    redirect_to action: :show
  end

  private
  # Anonymous visitors to #show get the tracks/about template, and #index is
  # the same page for all of them. Both change only when a track syncs, which
  # purges them. See Track::InvalidateCloudflareCache.
  def cache_public_page! = cache_public_action!(edge_ttl: 1.day)

  def use_track
    @track = Track.find(params[:id])
    @user_track = UserTrack.for(current_user, @track)

    render_404 unless @track.accessible_by?(current_user)
  rescue ActiveRecord::RecordNotFound
    render_404
  end

  # Only a signed-in user has joined tracks to filter by, so a visitor's
  # status (or an unknown one) is ignored and every track is shown.
  def search_status
    return nil unless user_signed_in?
    return nil unless Track::Search::STATUSES.include?(params[:status].try(:to_sym))

    params[:status]
  end

  def setup_about
    @showcase_exercises = @user_track.exercises.order(Arel.sql("RANDOM()")).limit(3).to_a
  end
end
