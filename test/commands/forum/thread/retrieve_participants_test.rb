require "test_helper"

class Forum::Thread::RetrieveParticipantsTest < ActiveSupport::TestCase
  test "returns every row's users by id and sets each thread's starter and last poster" do
    starter = create :user
    poster = create :user
    last_poster = create :user
    thread = create :forum_thread, user: starter
    thread.update_columns(participant_ids: [starter.id, poster.id], last_post_user_id: last_poster.id)

    threads = Forum::Thread.where(id: thread.id).to_a
    users = Forum::Thread::RetrieveParticipants.(threads)

    assert_equal [starter, poster, last_poster].map(&:id).sort, users.keys.sort
    assert threads.first.association(:user).loaded?
    assert threads.first.association(:last_post_user).loaded?
    assert_equal last_poster, threads.first.last_post_user
  end
end
