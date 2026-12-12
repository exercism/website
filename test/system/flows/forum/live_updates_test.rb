require "application_system_test_case"

module Flows
  module Forum
    class LiveUpdatesTest < ApplicationSystemTestCase
      include CapybaraHelpers
      include WebsocketsHelpers

      test "a reply from someone else appears on an open thread, and a deleted thread goes to its category" do
        thread = create :forum_thread, category: ::Forum::Category.find(:off_topic)
        create(:forum_post, thread:, content_markdown: "The opening post")

        use_capybara_host do
          sign_in!
          visit forum_thread_path(thread.slug, thread)
          assert_text "The opening post"
          wait_for_websocket_subscriptions(channel: "InertiaChannel")

          ::Forum::Post::Create.(thread, create(:user, reputation: 0, roles: [:staff]), "A live reply")
          assert_text "A live reply"

          ::Forum::Thread::Delete.(thread)
          assert_text "This thread is no longer available"
          assert_current_path "/forum/off-topic"
        end
      end
    end
  end
end
