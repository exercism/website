require "test_helper"

class Git::SyncExerciseApproachesTest < ActiveSupport::TestCase
  test "keeps the submissions of an approach that is removed from the config" do
    exercise = create :practice_exercise
    approach = create(:exercise_approach, exercise:)
    solution = create(:practice_solution, exercise:)
    submission = create(:submission, solution:, approach:)

    Git::Exercise::Approaches.any_instance.stubs(approaches: [], config_introduction: nil)
    Git::Track.any_instance.stubs(find_exercise: { slug: exercise.slug })
    Git::SyncExerciseApproachIntroduction.stubs(:call)

    Git::SyncExerciseApproaches.(exercise)

    assert_empty exercise.approaches.reload
    assert_nil Exercise::Approach.find_by(id: approach.id)
    assert_nil submission.reload.approach_id
  end
end
