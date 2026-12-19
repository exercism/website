class Tooling::Representer::HandleDeploy
  include Mandate

  queue_as :dribble

  initialize_with :track

  def call
    @old_representer_version = track.representer_version
    Track::UpdateRepresenterVersion.(track)
    rerun_track!
  end

  private
  attr_reader :old_representer_version

  def rerun_track!
    return unless track.has_representer?
    return if old_representer_version == track.representer_version

    Submission::Representation::RerunForTrack.defer(track)
  end
end
