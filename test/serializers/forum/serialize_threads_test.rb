require "test_helper"

class Forum::SerializeThreadsTest < ActiveSupport::TestCase
  test "does not query profiles per author" do
    category = create :forum_category
    5.times do
      user = create :user
      create(:user_profile, user:)
      thread = create(:forum_thread, category:, user:, last_post_user: user)
      create :forum_post, thread:, user:
    end

    count_profile_queries = lambda do
      queries = []
      sub = ActiveSupport::Notifications.subscribe("sql.active_record") do |*, p|
        queries << p[:sql] if /FROM `user_profiles`/.match?(p[:sql])
      end
      Forum::SerializeThreads.(Forum::Thread::Retrieve.(category:, include_staff_only: true).to_a)
      ActiveSupport::Notifications.unsubscribe(sub)
      queries.size
    end

    assert_operator count_profile_queries.(), :<=, 1
  end
end
