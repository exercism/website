require "application_system_test_case"
require_relative "../../../support/capybara_helpers"

module Flows
  module Settings
    class UserChangesCommunicationPrefrencesTest < ApplicationSystemTestCase
      include CapybaraHelpers

      test "user updates communication preferences" do
        user = create :user

        use_capybara_host do
          sign_in!(user)

          visit communication_preferences_settings_path
          find("button[role=switch][aria-labelledby=communication-preference-email_on_mentor_started_discussion_notification]").click

          assert_selector "button[role=switch][aria-checked=false]:not([disabled])"
        end

        refute user.communication_preferences.reload.email_on_mentor_started_discussion_notification
      end
    end
  end
end
