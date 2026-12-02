require "test_helper"

class CheckContentJobTest < ActiveJob::TestCase
  test "checks the content" do
    content = create :solution_comment

    Moderation::CheckContent.expects(:call).with(content)

    CheckContentJob.perform_now(content)
  end
end
