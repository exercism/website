# The exercises that the composer's exercise picker offers for a track.
class API::Forum::Tracks::ExercisesController < API::Forum::BaseController
  def index
    track = ::Track.find_by(slug: params[:track_slug])
    return render_track_not_found if track.nil?

    render json: { exercises: ::Forum::SerializeExercises.(track.exercises.available.order(:title)) }
  end
end
