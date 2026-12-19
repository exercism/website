require 'test_helper'

class Tooling::Representer::HandleDeployTest < ActiveSupport::TestCase
  test "reruns the whole track when the representer version changed" do
    track = create :track, :random_slug, representer_version: 1

    Submission::Representation::RerunForTrack.expects(:defer).with(track).once

    Tooling::Representer::HandleDeploy.(track)
  end

  test "doesn't rerun the track when the representer version didn't change" do
    track = create :track, :random_slug, representer_version: 2

    Submission::Representation::RerunForTrack.expects(:defer).never

    Tooling::Representer::HandleDeploy.(track)
  end

  test "doesn't rerun a track without its own representer" do
    track = create :track, :random_slug, representer_version: 1, has_representer: false

    Submission::Representation::RerunForTrack.expects(:defer).never

    Tooling::Representer::HandleDeploy.(track)
  end

  test "update representer version" do
    track = create :track

    Track::UpdateRepresenterVersion.expects(:call).with(track)

    Tooling::Representer::HandleDeploy.(track)
  end
end
