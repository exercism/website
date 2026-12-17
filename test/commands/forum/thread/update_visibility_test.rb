require "test_helper"

class Forum::Thread::UpdateVisibilityTest < ActiveSupport::TestCase
  setup { create :user, :system }

  test "a thread with a normal opening post is visible" do
    assert_visible build_thread
    assert_visible build_thread(opening: :unchecked_presume_safe)
  end

  test "an opening post waiting for Jev holds the thread back" do
    assert_hidden build_thread(opening: :unclassified)
    assert_hidden build_thread(opening: :unchecked_presume_unsafe)
  end

  test "a flagged opening post holds the thread back" do
    assert_hidden build_thread(opening: :flagged)
  end

  test "a thread with no opening post is visible" do
    assert_visible build_thread(opening: nil)
  end

  test "a held thread shows once someone else has a reply that others see" do
    %i[unchecked_presume_unsafe flagged].each do |opening|
      assert_visible build_thread(opening:, replies: [{}])
      assert_visible build_thread(opening:, replies: [{ moderation_status: :unchecked_presume_safe }])
      assert_visible build_thread(opening:, replies: [{ moderation_status: :approved }])
    end
  end

  test "replies that others don't see, or that the author wrote, don't release a held thread" do
    [
      { moderation_status: :unchecked_presume_unsafe },
      { moderation_status: :unclassified },
      { moderation_status: :flagged },
      { author: :author },
      { author_status: :purgatory },
      { author_status: :disabled }
    ].each do |reply|
      assert_hidden build_thread(opening: :flagged, replies: [reply])
    end
  end

  test "one reply that others see is enough among replies that they don't" do
    assert_visible build_thread(opening: :flagged, replies: [{ moderation_status: :flagged }, { author_status: :disabled }, {}])
  end

  test "an author in purgatory or disabled holds all their threads back" do
    %i[purgatory disabled].each do |status|
      assert_hidden build_thread(author_status: status)
      assert_hidden build_thread(author_status: status, replies: [{ author: :author }])
      assert_hidden build_thread(author_status: status, replies: [{ moderation_status: :flagged }])
    end
  end

  test "a held author's thread shows once someone else has a reply that others see" do
    %i[purgatory disabled].each do |status|
      assert_visible build_thread(author_status: status, replies: [{}])
      assert_visible build_thread(author_status: status, opening: :flagged, replies: [{}])
    end
  end

  test "the author and moderators always see a held thread, and others don't" do
    thread = build_thread(opening: :flagged)
    refute thread.visible
    moderator = create :user, roles: [:moderator]
    member = create :user

    [thread.user, moderator].each do |viewer|
      assert thread.visible_to?(viewer)
      assert_equal [thread], Forum::Thread.visible_to(viewer).to_a
      assert_equal [thread], Forum::Thread.listed_for(viewer).to_a
    end
    [nil, member].each do |viewer|
      refute thread.visible_to?(viewer)
      assert_empty Forum::Thread.visible_to(viewer)
      assert_empty Forum::Thread.listed_for(viewer)
    end
    assert_empty Forum::Thread.listed
  end

  test "everyone sees a visible thread" do
    thread = build_thread
    [nil, create(:user), thread.user, create(:user, roles: [:moderator])].each do |viewer|
      assert thread.visible_to?(viewer)
      assert_equal [thread], Forum::Thread.listed_for(viewer).to_a
    end
    assert_equal [thread], Forum::Thread.listed.to_a
  end

  test "the flag is corrected from either wrong value" do
    thread = build_thread(opening: :flagged)
    thread.update_column(:visible, true)
    Forum::Thread::UpdateVisibility.(thread.reload)
    refute thread.reload.visible

    thread = build_thread
    thread.update_column(:visible, false)
    Forum::Thread::UpdateVisibility.(thread.reload)
    assert thread.reload.visible
  end

  test "UpdateVisibilities gives the same answers as UpdateVisibility" do
    threads = [
      build_thread,
      build_thread(opening: :flagged),
      build_thread(opening: :unchecked_presume_unsafe, replies: [{}]),
      build_thread(opening: :flagged, replies: [{ moderation_status: :flagged }, { author: :author }]),
      build_thread(author_status: :purgatory),
      build_thread(author_status: :disabled, replies: [{}]),
      build_thread(author_status: :purgatory, replies: [{ author_status: :disabled }])
    ]
    expected = threads.map { |thread| computed_visibility(thread) }

    [true, false].each do |start|
      Forum::Thread.where(id: threads).update_all(visible: start)
      Forum::Thread::UpdateVisibilities.(Forum::Thread.where(id: threads))
      assert_equal expected, threads.map { |thread| thread.reload.visible }, "from #{start}"
    end
    assert_includes expected, true
    assert_includes expected, false
  end

  test "a known answer is stored without looking at the thread's posts" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user, moderation_status: :flagged
    refute thread.reload.visible

    assert_no_queries_matching(/forum_posts|users/) do
      Forum::Thread::UpdateVisibility.(thread, visibility: true)
    end
    assert thread.reload.visible
  end

  test "a thread with nothing held is visible without looking at its replies" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    thread.update_column(:visible, false)

    assert_no_queries_matching(/number > 1|number" != /) do
      Forum::Thread::UpdateVisibility.(thread.reload)
    end
    assert thread.reload.visible
  end

  test "it writes only when the answer changes" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user

    assert_no_queries_matching(/UPDATE "forum_threads"/) do
      Forum::Thread::UpdateVisibility.(thread.reload)
    end
    assert_equal 0, Forum::Thread::UpdateVisibilities.(Forum::Thread.where(id: thread.id))
  end

  private
  def assert_visible(thread) = assert(computed_visibility(thread), "expected #{thread.id} to be visible")
  def assert_hidden(thread) = refute(computed_visibility(thread), "expected #{thread.id} to be hidden")

  # Starts from the wrong value, so the answer must be worked out and stored.
  def computed_visibility(thread)
    thread.update_column(:visible, !thread.visible)
    Forum::Thread::UpdateVisibility.(thread.reload)
    thread.reload.visible
  end

  # replies: hashes of moderation_status:, author_status: and author: :author.
  # A disabled author's posts get the author_disabled status, as disabling them does.
  def build_thread(opening: :checked, author_status: :none, replies: [])
    thread = create :forum_thread, user: create(:user, moderation_status: author_status)
    create :forum_post, thread:, user: thread.user, number: 1, moderation_status: opening if opening
    replies.each do |reply|
      user = reply[:author] == :author ? thread.user : create(:user, moderation_status: reply.fetch(:author_status, :none))
      create :forum_post, thread:, user:, **reply.slice(:moderation_status)
    end
    User.where(id: thread.posts.select(:user_id), moderation_status: :disabled).find_each { Moderation::HideContentByAuthor.(it) }
    thread
  end

  def assert_no_queries_matching(pattern, &)
    queries = []
    callback = ->(*, payload) { queries << payload[:sql] }
    ActiveSupport::Notifications.subscribed(callback, "sql.active_record", &)
    assert_empty queries.grep(pattern)
  end
end
