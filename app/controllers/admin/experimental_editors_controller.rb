module Admin
  # The editor with experimental features enabled, against a real exercise.
  #
  # This exists so that work which is not ready for students - currently running
  # the tests client-side, on a wasm kernel - can be exercised on production
  # without being exposed to anyone. The flag is what keeps the two apart: the
  # student-facing editor passes `experimental: false` and behaves exactly as it
  # did before, so this page can ship on its own.
  class ExperimentalEditorsController < Admin::BaseController
    include CrossOriginIsolation
    include RenderEditorConcern

    # The kernel needs SharedArrayBuffer, which needs cross-origin isolation,
    # which the browser only grants on a real navigation. See
    # RenderEditorConcern#render_editor.
    before_action :cross_origin_isolate!, only: %i[show]

    # The server renders a skeleton of the editor, which the browser shows
    # while the editor's JavaScript loads (see pages/Tracks/Exercises/Edit.tsx)
    inertia_ssr! only: :show

    def index
      @tracks = Track.where(slug: Track::CLIENT_SIDE_TEST_RUNNER_SLUGS).order(:title).includes(:exercises)
    end

    def show
      @track = Track.where(slug: Track::CLIENT_SIDE_TEST_RUNNER_SLUGS).find_by!(slug: params[:track_slug])
      @exercise = @track.exercises.find_by!(slug: params[:exercise_slug])

      # Solution::Create refuses to create a solution on a track the user has
      # not joined, so joining is part of opening this page. That is a visible
      # side effect - joined tracks show on a profile - but the alternative is
      # making every maintainer join the track by hand before the page works at all.
      #
      # Asked directly rather than through UserTrack.for, which memoises into
      # Current for the request: a miss there would cache the external track and
      # Solution::Create would still refuse, having joined or not.
      UserTrack::Create.(current_user, @track) unless UserTrack.exists?(user: current_user, track: @track)

      solution = Solution.find_by(user: current_user, exercise: @exercise) ||
                 Solution::Create.(current_user, @exercise)

      # The editor fills the page, so it uses the Inertia layout and has no
      # admin sidebar.
      render_editor(solution, experimental: true)
    rescue ExerciseLockedError
      redirect_to admin_experimental_editors_path,
        alert: "#{@exercise.title} is locked for you on the #{@track.title} track. Unlock it there first, then open it here."
    end
  end
end
