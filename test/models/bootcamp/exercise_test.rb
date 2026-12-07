require 'test_helper'

class Bootcamp::ExerciseTest < ActiveSupport::TestCase
  test "language comes from the list of exercises" do
    project = create :bootcamp_project, slug: "assorted"

    assert_equal "frontend", create(:bootcamp_exercise, project:, slug: "nasa").language
    assert_nil create(:bootcamp_exercise, project:, slug: "not-listed").language
  end
end
