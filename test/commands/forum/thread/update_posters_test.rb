require "test_helper"

class Forum::Thread::UpdatePostersTest < ActiveSupport::TestCase
  test "lists the starter, the most frequent posters and the last poster, up to five" do
    starter, frequent, second, third, fourth, last = Array.new(6) { create :user }
    thread = create :forum_thread, user: starter
    [starter, fourth, third, frequent, third, frequent, frequent, second, second, fourth, last].each do |user|
      Forum::Post::Create.(thread, user, "Hello")
    end
    thread.posts.update_all(moderation_status: :skipped)
    Forum::Thread::UpdatePosters.(thread)

    assert_equal [starter, frequent, fourth, third, last].map(&:id), thread.reload.participant_ids
    assert_equal last, thread.last_post_user
  end

  test "leaves out deleted posts and posts by disabled authors" do
    starter, deleted, disabled = Array.new(3) { create :user }
    thread = create :forum_thread, user: starter
    Forum::Post::Create.(thread, starter, "Hello")
    deleted_post = Forum::Post::Create.(thread, deleted, "Hello")
    Forum::Post::Create.(thread, disabled, "Hello")

    thread.posts.update_all(moderation_status: :skipped)
    Forum::Post::Delete.(deleted_post)
    disabled.update_column(:moderation_status, :disabled)
    Forum::Thread::UpdatePosters.(thread)

    assert_equal [starter.id], thread.reload.participant_ids
    assert_equal starter, thread.last_post_user
  end

  test "leaves out of People the authors of posts that others don't see as normal, but keeps the last post" do
    starter, replier, waiting, flagged, purgatory = Array.new(5) { create :user }
    purgatory.update_column(:moderation_status, :purgatory)
    thread = create :forum_thread, user: starter
    create :forum_post, thread:, user: starter
    create :forum_post, thread:, user: replier
    create :forum_post, thread:, user: flagged, moderation_status: :flagged
    create :forum_post, thread:, user: purgatory
    last = create :forum_post, thread:, user: waiting, moderation_status: :unchecked_presume_unsafe

    Forum::Thread::UpdatePosters.(thread)

    assert_equal [starter.id, replier.id], thread.reload.participant_ids
    assert_equal waiting, thread.last_post_user
    assert_equal last.created_at.to_i, thread.last_posted_at.to_i
  end

  test "leaves the starter out of People while others see the opening post as being checked" do
    starter, replier = Array.new(2) { create :user }
    thread = create :forum_thread, user: starter
    create :forum_post, thread:, user: starter, moderation_status: :flagged
    create :forum_post, thread:, user: replier

    Forum::Thread::UpdatePosters.(thread)

    assert_equal [replier.id], thread.reload.participant_ids
  end

  test "works People out again when a replier goes into or out of purgatory" do
    starter, replier = Array.new(2) { create :user }
    thread = create :forum_thread, user: starter
    create :forum_post, thread:, user: starter
    create :forum_post, thread:, user: replier
    Forum::Thread::UpdatePosters.(thread)

    replier.update_column(:moderation_status, :purgatory)
    Forum::Post.moderation_author_status_changed!(replier, from: :none)
    perform_enqueued_jobs
    assert_equal [starter.id], thread.reload.participant_ids

    replier.update_column(:moderation_status, :none)
    Forum::Post.moderation_author_status_changed!(replier, from: :purgatory)
    perform_enqueued_jobs
    assert_equal [starter.id, replier.id], thread.reload.participant_ids
  end
end
