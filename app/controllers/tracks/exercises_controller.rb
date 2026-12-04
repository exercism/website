class Tracks::ExercisesController < ApplicationController
  include UseTrackExerciseSolutionConcern
  include CrossOriginIsolation

  # The editor is cross-origin isolated on the tracks that run tests in the
  # browser (see CrossOriginIsolation). Isolation applies only to a real
  # browser navigation, so the editor renders with the full Inertia layout
  # (never the turbo_frame one). A frame request receives a whole document,
  # whose turbo-visit-control meta tag then tells Turbo to reload the page
  # properly. Every track's editor renders that way, isolated or not: one code
  # path, and the cost is a reload on the way in.
  layout -> { "turbo_frame" if turbo_frame_request? && action_name != "edit" }

  before_action :use_track!
  before_action :cross_origin_isolate!, only: %i[edit], if: -> { @track.client_side_test_runner? }
  before_action :use_exercise!, only: %i[show start edit complete tooltip no_test_runner]
  before_action :use_solution, only: %i[show edit complete tooltip]
  before_action :cache_public_action!, only: %i[tooltip]
  before_action :cache_show_action!, only: %i[show]
  before_action :cache_index_action!, only: %i[index]

  skip_before_action :authenticate_user!, only: %i[index show tooltip]
  skip_before_action :rate_limit_for_user!, only: %i[tooltip] # Scanning over this is a lot
  skip_before_action :verify_authenticity_token, only: :start

  def index
    @num_completed = @user_track.num_completed_exercises

    return unless stale?(etag: user_signed_in? ? @user_track : @track) # rubocop:disable Style/RedundantReturn
  end

  # TODO: (Optional) There is lots of logic in this view
  # that should be extracted into a view model
  # to allow for pre-caching of solution data
  def show
    @iteration = @solution.iterations.last if @solution

    # The exercise is part of the etag as a solution shows its exercise's docs,
    # and those can change without the solution changing.
    return unless stale?(etag: @solution ? [@solution, @iteration, @user_track, @exercise] : @exercise) # rubocop:disable Style/RedundantReturn
  end

  def tooltip
    return unless stale?(etag: user_signed_in? ? [@solution, @user_track, @exercise] : @exercise)

    render json: {
      exercise: SerializeExercise.(@exercise, user_track: @user_track),
      solution: (@solution ? SerializeSolution.(@solution, user_track: @user_track) : nil),
      track: SerializeTrack.(@exercise.track, @user_track)
    }
  end

  def edit
    return redirect_to(action: :show) if @user_track.external?
    return redirect_to(action: :no_test_runner) unless @exercise.has_test_runner?

    @solution ||= Solution::Create.(current_user, @exercise)

    # Cross-origin isolation only comes with a real browser navigation (see
    # CrossOriginIsolation), so an Inertia visit from another page has to
    # become a full page load.
    return inertia_location(request.original_url) if request.inertia? && @track.client_side_test_runner?

    editor = ReactComponents::Editor.new(@solution).data
    render_inertia "Tracks/Exercises/Edit",
      props: editor.merge(
        local_test_runner: inertia_raw_keys(editor[:local_test_runner]),
        meta: page_meta
      ),
      stylesheets: %w[editor track]
  rescue ExerciseLockedError
    redirect_to action: :show
  end

  def no_test_runner
    redirect_to(action: :edit) if @exercise.has_test_runner?
  end

  private
  def english_exercise_docs?
    return false unless action_name == "show" && params[:exercise_locale] == "en"

    !!@solution&.docs_for_newer_version?
  end

  # The exercise list only changes when the track syncs, which purges it.
  # See Track::InvalidateCloudflareCache.
  def cache_index_action! = cache_public_action!(edge_ttl: 1.day)

  # An exercise page only changes when the exercise syncs, which purges it.
  # See Exercise::InvalidateCloudflareCache.
  def cache_show_action! = cache_public_action!(edge_ttl: 1.day)

  def use_exercise!
    @exercise = @track.exercises.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render_404
  end
end
