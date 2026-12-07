require "test_helper"

class Git::Exercise::CheckForTestableChangesBetweenVersionsTest < ActiveSupport::TestCase
  test "true when any non-documentation files have changed" do
    exercise = create :practice_exercise, slug: 'satellite', git_sha: '13a73eb2f87254c30e7eea82a0f76f59111486aa'

    assert Git::Exercise::CheckForTestableChangesBetweenVersions.(exercise, 'satellite',
      'cfd8cf31bb9c90fd9160c82db69556a47f7c2a54')
  end

  test "false when only documentation files have changed" do
    exercise = create :practice_exercise, slug: 'satellite', git_sha: '87448759c3f447c0a20db660b278a628e299e602'

    refute Git::Exercise::CheckForTestableChangesBetweenVersions.(exercise, 'satellite',
      '13a73eb2f87254c30e7eea82a0f76f59111486aa')
  end

  test "true when the old commit is missing" do
    exercise = create :practice_exercise, slug: 'satellite', git_sha: '13a73eb2f87254c30e7eea82a0f76f59111486aa'

    assert Git::Exercise::CheckForTestableChangesBetweenVersions.(exercise, 'satellite', 'a' * 40)
  end

  test "raises when the git diff fails" do
    exercise = create :practice_exercise, slug: 'satellite', git_sha: '13a73eb2f87254c30e7eea82a0f76f59111486aa'

    Open3.expects(:capture3).returns(["", "fatal: unable to read tree", stub(success?: false)]) # rubocop:disable Naming/VariableNumber

    assert_raises Git::Exercise::GenerateDiffBetweenVersions::GitCommandFailedError do
      Git::Exercise::CheckForTestableChangesBetweenVersions.(exercise, 'satellite', 'cfd8cf31bb9c90fd9160c82db69556a47f7c2a54')
    end
  end
end
