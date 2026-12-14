require "application_system_test_case"

module Flows
  module Forum
    class LiveUpdatesTest < ApplicationSystemTestCase
      include CapybaraHelpers
      include WebsocketsHelpers

      test "a reply from someone else appears on an open thread" do
        use_capybara_host do
          thread = visit_thread

          ::Forum::Post::Create.(thread, create(:user, reputation: 0, roles: [:staff]), "A live reply")
          assert_text "A live reply"
        end
      end

      test "a thread deleted while it is open stays on the page, and a dialog says so" do
        use_capybara_host do
          thread = visit_thread

          # The page learns that the thread has gone from its refresh's 404, which
          # the browser logs.
          expecting_errors do
            ::Forum::Thread::Delete.(thread)
            assert_text "This thread has been deleted"
            assert_current_path forum_thread_path(thread.slug, thread)

            click_on "Close"
            assert_no_text "This thread has been deleted"
            assert_text "The opening post"
          end
        end
      end

      private
      def visit_thread
        thread = create :forum_thread, category: ::Forum::Category.find(:off_topic)
        create(:forum_post, thread:, content_markdown: "The opening post")

        sign_in!
        visit forum_thread_path(thread.slug, thread)
        assert_text "The opening post"
        wait_for_websocket_subscriptions(channel: "InertiaChannel")
        thread
      end
    end
  end
end
