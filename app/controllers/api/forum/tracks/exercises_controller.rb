# The exercises that the exercise pickers offer for a track. Signed-out
# visitors can read them too, for the search page's advanced panel, and so can
# users who haven't onboarded.
class API::Forum::Tracks::ExercisesController < API::Forum::BaseController
  skip_before_action :authenticate_user!
  skip_before_action :ensure_onboarded!

  def index
    track = ::Track.active.find_by(slug: params[:track_slug])
    return render_track_not_found if track.nil?

    render json: { exercises: ::Forum::SerializeExercises.(track.exercises.available.order(:title)) }
  end
end
