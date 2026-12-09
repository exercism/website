require "test_helper"

class Forum::Thread::AwardReputationTest < ActiveSupport::TestCase
  include ForumReputationHelpers

  test "gives each helper a token and marks the thread as awarded" do
    thread, solver, helper = thread_with_helpers(2)
    stub_jev_help!(solver: solver.handle, contributions: { solver.handle => 3, helper.handle => 1 })

    Forum::Thread::AwardReputation.(thread)

    assert_equal :solved, token_for(solver).level
    assert_equal 5, solver.reload.reputation
    assert_equal :positive, token_for(helper).level
    assert_equal 1, helper.reload.reputation
    assert thread.reload.reputation_awarded?
  end

  test "raises a token to a higher level, and marks the leaderboard periods for recalculation" do
    thread, helper = thread_with_helpers(1)
    User::ReputationToken::Create.(helper, :forum_help, thread:, level: :positive)
    User::ReputationPeriod.update_all(dirty: false)
    stub_jev_help!(solver: helper.handle, contributions: { helper.handle => 3 })

    Forum::Thread::AwardReputation.(thread)

    assert_equal :solved, token_for(helper).level
    assert_equal 5, helper.reload.reputation
    assert User::ReputationPeriod.where(user: helper, dirty: true).exists?
  end

  test "never lowers or removes a token" do
    thread, lowered, removed = thread_with_helpers(2)
    User::ReputationToken::Create.(lowered, :forum_help, thread:, level: :solved)
    User::ReputationToken::Create.(removed, :forum_help, thread:, level: :significant)
    stub_jev_help!(contributions: { lowered.handle => 1, removed.handle => 0 })

    Forum::Thread::AwardReputation.(thread)

    assert_equal :solved, token_for(lowered).level
    assert_equal :significant, token_for(removed).level
  end

  test "leaves the thread waiting if Jev fails" do
    thread, helper = thread_with_helpers(1)
    stub_request(:post, Exercism.config.jev_api_url).to_return(status: 500)

    Forum::Thread::AwardReputation.(thread)

    refute thread.reload.reputation_awarded?
    assert_nil token_for(helper)
  end

  test "leaves the thread waiting and raises if anything else fails" do
    thread, = thread_with_helpers(1)
    Forum::Thread::DetermineHelpLevels.expects(:call).raises(RuntimeError)

    assert_raises(RuntimeError) { Forum::Thread::AwardReputation.(thread) }
    refute thread.reload.reputation_awarded?
  end

  test "skips a thread that is already awarded" do
    thread, = thread_with_helpers(1)
    thread.update!(reputation_awarded: true)
    Forum::Thread::DetermineHelpLevels.expects(:call).never

    Forum::Thread::AwardReputation.(thread)

    assert thread.reload.reputation_awarded?
  end

  test "a post written while Jev scores the thread leaves it waiting for the next run" do
    thread, helper = thread_with_helpers(1)
    Forum::Thread::DetermineHelpLevels.expects(:call).with do
      Forum::Post::Create.(thread, create(:user), "One more thing")
      true
    end.returns({ helper => :positive })

    Forum::Thread::AwardReputation.(thread)

    refute thread.reload.reputation_awarded?
    assert_equal :positive, token_for(helper).level
  end

  private
  def thread_with_helpers(count)
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    helpers = Array.new(count) { create(:forum_post, thread:).user }
    [thread, *helpers]
  end

  def token_for(user) = User::ReputationTokens::ForumHelpToken.find_by(user:)
end
