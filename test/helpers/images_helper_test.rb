require "test_helper"

class ImagesHelperTest < ActionView::TestCase
  include IconsHelper

  test "avatar draws the user's flair on the avatar" do
    user = create :user, flair: :moderator

    html = avatar(user)

    assert_includes html, "has-avatar-flair"
    assert_includes html, %(<span class="c-avatar-flair">)
    assert_includes html, "flair-moderator"
    assert_includes html, %(title="Moderator")
  end

  test "avatar has no flair badge without a flair" do
    user = create :user, flair: nil

    html = avatar(user)

    refute_includes html, "has-avatar-flair"
    refute_includes html, "c-avatar-flair"
  end

  test "avatar draws no flair badge when asked not to" do
    user = create :user, flair: :moderator

    html = avatar(user, flair: false)

    refute_includes html, "has-avatar-flair"
    refute_includes html, "c-avatar-flair"
  end

  test "avatar_link draws the user's flair on the avatar" do
    user = create :user, flair: :founder

    html = avatar_link(user)

    assert_includes html, "has-avatar-flair"
    assert_includes html, %(<span class="c-avatar-flair">)
    assert_includes html, "flair-staff"
  end

  test "avatar_link has no flair badge without a flair" do
    user = create :user, flair: nil

    html = avatar_link(user)

    refute_includes html, "c-avatar-flair"
  end

  test "avatar_link draws no flair badge when asked not to" do
    user = create :user, flair: :founder

    html = avatar_link(user, flair: false)

    refute_includes html, "has-avatar-flair"
    refute_includes html, "c-avatar-flair"
  end
end
