require "test_helper"

class Forum::Thread::CountFilterChoicesTest < ActiveSupport::TestCase
  test "counts each choice with the list's other filters applied" do
    user = create :user
    category = Forum::Category.find(:programming)
    create(:forum_thread, category:, user:)
    involved = create(:forum_thread, category:)
    create(:forum_post, thread: involved, user:)
    involved.update!(resolution_post: create(:forum_post, thread: involved))
    create :forum_thread_watch, user:, thread: involved, watching: true
    create(:forum_thread, category:)
    create(:forum_thread, user:)

    counts = Forum::Thread::CountFilterChoices.(user, category:)
    assert_equal({ "started" => 1, "involved" => 1, "watching" => 1 }, counts[:mine])
    assert_equal({ "resolved" => 1, "unresolved" => 2 }, counts[:status])

    counts = Forum::Thread::CountFilterChoices.(user, category:, mine: ["started"], status: "resolved")
    assert_equal({ "started" => 0, "involved" => 1, "watching" => 1 }, counts[:mine])
    assert_equal({ "resolved" => 0, "unresolved" => 1 }, counts[:status])
  end
end
