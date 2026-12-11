require "test_helper"

class User::ReputationTokens::ForumHelpTokenTest < ActiveSupport::TestCase
  test "creates successfully" do
    freeze_time do
      user = create :user
      track = create :track
      thread = create(:forum_thread, track:)

      User::ReputationToken::Create.(
        user,
        :forum_help,
        thread:,
        level: :positive
      )

      assert_equal 1, user.reputation_tokens.size
      rt = user.reputation_tokens.first

      assert_instance_of User::ReputationTokens::ForumHelpToken, rt
      assert_equal "You helped someone get unstuck <strong>on the forum</strong>", rt.text
      assert_equal "#{user.id}|forum_help|ForumThread##{thread.id}", rt.uniqueness_key
      assert_equal :mentoring, rt.category
      assert_equal :helped_on_forum, rt.reason
      assert_equal :positive, rt.level
      assert_equal 1, rt.value
      assert_equal Time.current.to_date, rt.earned_on
      assert_equal Exercism::Routes.forum_thread_url(thread.slug, thread), rt.rendering_data[:internal_url]
      assert_equal track, rt.track
    end
  end

  test "significant level is worth 3" do
    user = create :user
    thread = create :forum_thread

    rt = User::ReputationToken::Create.(user, :forum_help, thread:, level: :significant)

    assert_equal :significant, rt.level
    assert_equal 3, rt.value
    assert_equal 3, user.reload.reputation
  end

  test "solved level is worth 5" do
    user = create :user
    thread = create :forum_thread

    rt = User::ReputationToken::Create.(user, :forum_help, thread:, level: :solved)

    assert_equal :solved, rt.level
    assert_equal 5, rt.value
    assert_equal 5, user.reload.reputation
  end

  test "has no track if the thread has none" do
    user = create :user
    thread = create :forum_thread

    rt = User::ReputationToken::Create.(user, :forum_help, thread:, level: :positive)

    assert_nil rt.track
  end

  test "one token per user per thread" do
    user = create :user
    thread = create :forum_thread

    first = User::ReputationToken::Create.(user, :forum_help, thread:, level: :positive)
    second = User::ReputationToken::Create.(user, :forum_help, thread:, level: :solved)

    assert_equal first, second
    assert_equal 1, user.reputation_tokens.size
  end

  test "different users can each have a token for the same thread" do
    thread = create :forum_thread
    user_1 = create :user
    user_2 = create :user

    User::ReputationToken::Create.(user_1, :forum_help, thread:, level: :positive)
    User::ReputationToken::Create.(user_2, :forum_help, thread:, level: :solved)

    assert_equal 1, user_1.reputation_tokens.size
    assert_equal 1, user_2.reputation_tokens.size
  end

  test "changing the level changes the value and the user's reputation" do
    user = create :user
    thread = create :forum_thread

    rt = User::ReputationToken::Create.(user, :forum_help, thread:, level: :positive)
    assert_equal 1, user.reload.reputation

    rt.update!(level: :solved)

    assert_equal 5, rt.reload.value
    assert_equal 5, user.reload.reputation
  end

  test "renders without a link once its thread is deleted, in every locale" do
    helper = create :user
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    create :forum_post, thread:, user: helper
    token = User::ReputationToken::Create.(helper, :forum_help, thread:, level: :solved)
    assert token.rendering_data[:internal_url].present?
    # The helper's reply goes first, so they have no post left in the thread.
    Forum::Post::Delete.(thread.posts.find_by(user: helper))

    perform_enqueued_jobs { Forum::Thread::Delete.(thread) }

    token = User::ReputationToken.find(token.id)
    assert_nil token.rendering_data[:internal_url]
    I18n.with_locale(:de) { assert_nil User::ReputationToken.find(token.id).rendering_data[:internal_url] }
    assert_equal 5, helper.reload.reputation
  end
end
