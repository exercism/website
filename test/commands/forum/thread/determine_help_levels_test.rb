require "test_helper"

class Forum::Thread::DetermineHelpLevelsTest < ActiveSupport::TestCase
  include ForumReputationHelpers

  test "sends the thread and the questions to Jev" do
    opener = create :user, handle: "stuck"
    helper = create :user, handle: "helper"
    thread = create :forum_thread, user: opener, title: "Stuck on Lasagna"
    create :forum_post, thread:, user: opener, content_markdown: "I'm stuck"
    answer = create :forum_post, thread:, user: helper, content_markdown: "Try this"
    thread.update!(resolution_post: answer)
    stub_jev_help!(contributions: { "helper" => 3 })

    Forum::Thread::DetermineHelpLevels.(thread)

    assert_requested(:post, Exercism.config.jev_api_url) do |request|
      body = JSON.parse(request.body)
      contribution = body["questions"]["contribution:helper"]
      body["model"] == Exercism.config.jev_model &&
        body["state"] == {
          "context" => "This is a thread from Exercism's community forum, where people practise coding skills together " \
                       "and help each other. We award reputation points to each person who materially contributed to the thread.",
          "thread_title" => "Stuck on Lasagna",
          "posts" => [
            { "number" => 1, "author" => "stuck", "body" => "I'm stuck" },
            { "number" => 2, "author" => "helper", "body" => "Try this", "marked_as_answer" => true }
          ]
        } &&
        body["questions"].keys == %w[contribution:helper needs_help solver] &&
        contribution["type"] == "choice" && contribution["criteria"] == { "0" => nil, "1" => nil, "3" => nil } &&
        contribution["instructions"].start_with?("Did @helper make a meaningful contribution to @stuck getting unstuck") &&
        contribution["instructions"].end_with?("that does not help @stuck, award 0.") &&
        body["questions"]["needs_help"] == {
          "type" => "noul", "instructions" => "Is this conversation a student requiring help or guidance?"
        } &&
        body["questions"]["solver"] == {
          "type" => "choice", "instructions" => "Who gave the solution to the OP's problem?",
          "criteria" => { "helper" => nil, "nobody" => nil }
        }
    end
  end

  test "leaves out posts waiting for moderation, the opener and the system and ghost users" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    helper = create :user
    create :forum_post, thread:, user: helper
    create :forum_post, thread:, user: thread.user
    create :forum_post, thread:, moderation_status: :unclassified
    create :forum_post, thread:, user: create(:user, :system)
    create :forum_post, thread:, user: create(:user, :ghost)
    stub_jev_help!(contributions: { helper.handle => 1 })

    Forum::Thread::DetermineHelpLevels.(thread)

    assert_requested(:post, Exercism.config.jev_api_url) do |request|
      body = JSON.parse(request.body)
      body["state"]["posts"].map { |post| post["number"] } == [1, 2, 3, 5, 6] &&
        body["questions"].keys == ["contribution:#{helper.handle}", "needs_help", "solver"]
    end
  end

  test "sends Jev the first posts of a long thread, cut short, and the answer" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user, content_markdown: "x" * 20
    create :forum_post, thread:, user: create(:user, handle: "early")
    create :forum_post, thread:, user: create(:user, handle: "late")
    answer = create :forum_post, thread:, user: create(:user, handle: "answerer")
    thread.update!(resolution_post: answer)
    stub_jev_help!(contributions: { "early" => 1, "answerer" => 3 })

    with_caps(max_posts: 2, max_post_length: 10) { Forum::Thread::DetermineHelpLevels.(thread) }

    assert_requested(:post, Exercism.config.jev_api_url) do |request|
      body = JSON.parse(request.body)
      body["state"]["posts"].map { |post| post["number"] } == [1, 2, 4] &&
        body["state"]["posts"].first["body"] == "#{'x' * 7}..." &&
        body["questions"]["solver"]["criteria"].keys == %w[early answerer nobody]
    end
  end

  test "doesn't ask Jev if nobody else posted" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    create :forum_post, thread:, user: thread.user

    assert_empty Forum::Thread::DetermineHelpLevels.(thread)
    assert_not_requested(:post, Exercism.config.jev_api_url)
  end

  test "gives the solver solved, and the others a level from their contribution" do
    thread, solver, significant, positive, none = thread_with_helpers(4)
    stub_jev_help!(solver: solver.handle, contributions: {
      solver.handle => 1, significant.handle => 3, positive.handle => 1, none.handle => 0
    })

    levels = Forum::Thread::DetermineHelpLevels.(thread)

    assert_equal({ solver => :solved, significant => :significant, positive => :positive }, levels)
  end

  test "has no solver if Jev says nobody solved it" do
    thread, helper = thread_with_helpers(1)
    stub_jev_help!(solver: "nobody", contributions: { helper.handle => 3 })

    assert_equal({ helper => :significant }, Forum::Thread::DetermineHelpLevels.(thread))
  end

  test "has no solver if the solver's contribution scored 0" do
    thread, solver, helper = thread_with_helpers(2)
    stub_jev_help!(solver: solver.handle, contributions: { solver.handle => 0, helper.handle => 1 })

    assert_equal({ helper => :positive }, Forum::Thread::DetermineHelpLevels.(thread))
  end

  test "gives nobody anything if the thread isn't someone needing help" do
    thread, solver, helper = thread_with_helpers(2)
    stub_jev_help!(needs_help: 0.49, solver: solver.handle, contributions: { solver.handle => 3, helper.handle => 3 })

    assert_empty Forum::Thread::DetermineHelpLevels.(thread)
  end

  test "counts a needs_help score of exactly 0.5 as needing help" do
    thread, helper = thread_with_helpers(1)
    stub_jev_help!(needs_help: 0.5, contributions: { helper.handle => 1 })

    assert_equal({ helper => :positive }, Forum::Thread::DetermineHelpLevels.(thread))
  end

  test "raises Unavailable when Jev fails or its answer can't be read" do
    thread, = thread_with_helpers(1)

    stub_request(:post, Exercism.config.jev_api_url).to_return(status: 500)
    assert_raises(Jev::Ask::Unavailable) { Forum::Thread::DetermineHelpLevels.(thread) }

    stub_jev_help!(contributions: {})
    assert_raises(Jev::Ask::Unavailable) { Forum::Thread::DetermineHelpLevels.(thread) }
  end

  private
  def thread_with_helpers(count)
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    helpers = Array.new(count) { create(:forum_post, thread:).user }
    [thread, *helpers]
  end

  def with_caps(max_posts:, max_post_length:)
    klass = Forum::Thread::DetermineHelpLevels
    original = [klass::MAX_POSTS, klass::MAX_POST_LENGTH]
    silence_warnings do
      klass.const_set(:MAX_POSTS, max_posts)
      klass.const_set(:MAX_POST_LENGTH, max_post_length)
    end
    yield
  ensure
    silence_warnings do
      klass.const_set(:MAX_POSTS, original[0])
      klass.const_set(:MAX_POST_LENGTH, original[1])
    end
  end
end
