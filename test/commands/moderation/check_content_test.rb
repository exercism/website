require "test_helper"

class Moderation::CheckContentTest < ActiveSupport::TestCase
  test "does not ask Jev about trusted, approved or disabled authors" do
    Moderation::AskJev.expects(:call).never

    authors = [
      create(:user, roles: [:staff]),
      create(:user, moderation_status: :approved),
      create(:user, moderation_status: :disabled)
    ]
    authors.each { |author| Moderation::CheckContent.(author, create(:user)) }
  end

  test "does nothing when Jev does not flag the content" do
    author = create :user, roles: []

    Moderation::CheckContent.(author, create(:user))

    assert author.reload.moderation_none?
  end

  test "puts an untrusted author in purgatory when Jev flags the content" do
    system_user = create :user, :system
    author = create :user, roles: []
    Moderation::AskJev.expects(:call).returns(Moderation::AskJev::Result.new(true, "Links to a casino"))

    Moderation::CheckContent.(author, create(:user))

    assert author.reload.in_purgatory?
    action = ModerationAction.last
    assert_equal [system_user, "Flagged by Jev: Links to a casino"], [action.actor, action.reason]
  end

  test "holds only the content when Jev flags a maturing author" do
    author = create :user, roles: []
    author.data.update!(insiders_status: :active)
    content = mock
    content.expects(:hold!)
    Moderation::AskJev.expects(:call).returns(Moderation::AskJev::Result.new(true, "Spam"))

    Moderation::CheckContent.(author.reload, content)

    assert author.reload.moderation_none?
  end
end
