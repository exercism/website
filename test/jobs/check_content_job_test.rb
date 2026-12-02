require "test_helper"

class CheckContentJobTest < ActiveJob::TestCase
  test "checks the content" do
    author = create :user
    content = create :user

    Moderation::CheckContent.expects(:call).with(author, content)

    CheckContentJob.perform_now(author, content)
  end
end
