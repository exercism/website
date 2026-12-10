require "test_helper"

class User::SetFlairTest < ActiveSupport::TestCase
  test "shows a flair the user holds" do
    user = create :user, flairs: %i[founder insider], flair: :founder

    assert User::SetFlair.(user, "insider")
    assert_equal :insider, user.reload.flair
  end

  test "accepts a symbol as readily as a string" do
    user = create :user, flairs: %i[founder insider], flair: :founder

    assert User::SetFlair.(user, :insider)
    assert_equal :insider, user.reload.flair
  end

  test "leaves the flair alone for one the user doesn't hold" do
    user = create :user, flairs: %i[insider], flair: :insider

    refute User::SetFlair.(user, "founder")
    assert_equal :insider, user.reload.flair
  end

  test "leaves the flair alone for an unknown flair" do
    user = create :user, flairs: %i[insider], flair: :insider

    refute User::SetFlair.(user, "wizard")
    assert_equal :insider, user.reload.flair
  end

  test "leaves the flair alone for a blank flair" do
    user = create :user, flairs: %i[insider], flair: :insider

    refute User::SetFlair.(user, "")
    assert_equal :insider, user.reload.flair
  end
end
