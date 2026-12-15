require "application_system_test_case"
require_relative "../../../support/capybara_helpers"

module Flows
  module Settings
    class UserSavesVimrcTest < ApplicationSystemTestCase
      include CapybaraHelpers

      test "user saves a vimrc from the editor settings" do
        user = create :user
        exercise = create :concept_exercise
        create :user_track, user:, track: exercise.track
        solution = create(:concept_solution, user:, exercise:)

        use_capybara_host do
          sign_in!(user)
          visit edit_track_exercise_path(solution.track, solution.exercise)

          find(".settings-btn").click
          find("label", text: "Vim").click
          click_on "manage a custom vimrc file"
          fill_in "vimrc", with: "map <Space> <C-F>\nset number"
          assert_text "These lines will be skipped:"
          click_on "Save"

          assert_no_css ".m-vimrc"
        end

        assert_equal "map <Space> <C-F>\nset number", user.reload.vimrc
      end
    end
  end
end
