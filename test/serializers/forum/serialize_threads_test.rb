require "test_helper"

class Forum::SerializeThreadsTest < ActiveSupport::TestCase
  test "loads every thread's people in one query, and no tracks or exercises" do
    category = Forum::Category.find(:programming)
    track = create :track
    exercise = create(:practice_exercise, track:)
    3.times do
      user = create :user
      create(:user_profile, user:)
      thread = create(:forum_thread, category:, user:, last_post_user: user, track:, exercise:)
      create :forum_post, thread:, user:
    end
    threads = Forum::Thread::Retrieve.(category:).to_a

    assert_queries_match(/FROM "users"/, count: 1) do
      assert_queries_match(/FROM "user_profiles"/, count: 1) do
        assert_no_queries_match(/FROM "(tracks|exercises)"/) { Forum::SerializeThreads.(threads) }
      end
    end
  end
end
