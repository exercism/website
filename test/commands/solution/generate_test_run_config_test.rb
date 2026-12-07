require "test_helper"

class Solution::GenerateTestRunConfigTest < ActiveSupport::TestCase
  test "nil for a track whose tests run on the server" do
    solution = create :practice_solution, exercise: create(:practice_exercise, track: create(:track, slug: "ruby"))

    assert_nil Solution::GenerateTestRunConfig.(solution)
  end

  test "files for javascript, which runs its tests in the browser" do
    solution = create :practice_solution, exercise: create(:practice_exercise, track: create(:track, slug: "javascript"))
    Git::Exercise.any_instance.stubs(:tooling_files).returns({ "hello.spec.js" => "..." })

    assert_equal({ files: { "hello.spec.js" => "..." } }, Solution::GenerateTestRunConfig.(solution))
  end
end
