require "test_helper"

class Forum::SerializeThreadParticipantsTest < ActiveSupport::TestCase
  test "lists each person once, in the order they first posted" do
    thread = create :forum_thread
    alice = create :user, handle: "alice"
    bob = create :user, handle: "bob"
    create :forum_post, thread:, user: bob
    create :forum_post, thread:, user: alice
    create :forum_post, thread:, user: bob

    assert_equal(%w[bob alice], Forum::SerializeThreadParticipants.(thread).map { |p| p[:handle] })
  end

  test "leaves out people whose posts were all deleted, and stops at the limit" do
    thread = create :forum_thread
    3.times { create :forum_post, thread:, user: create(:user) }
    create :forum_post, thread:, user: create(:user), deleted_at: Time.current

    assert_equal 2, Forum::SerializeThreadParticipants.(thread, limit: 2).size
    assert_equal 3, Forum::SerializeThreadParticipants.(thread).size
  end
end
