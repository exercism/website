require "test_helper"

class User::StoreExternalAvatarTest < ActiveSupport::TestCase
  URL = "https://avatars.githubusercontent.com/u/5624255?v=4".freeze

  test "attaches a picture and drops the external url" do
    user = create :user, :external_avatar_url, version: 3

    User::StoreExternalAvatar.(user, URL, jpeg_bytes)

    user.reload
    assert user.avatar.attached?
    assert_equal "image/jpeg", user.avatar.content_type
    assert_equal jpeg_bytes, user.avatar.download
    assert_nil user.attributes['avatar_url']
    assert_operator user.version, :>, 3
  end

  test "leaves the user's updated_at alone" do
    user = create :user, :external_avatar_url
    user.update_column(:updated_at, 1.day.ago)
    original = user.reload.updated_at

    perform_enqueued_jobs do
      User::StoreExternalAvatar.(user, URL, jpeg_bytes)
    end

    user.reload
    assert user.avatar.attached?
    assert_nil user.attributes['avatar_url']
    assert_equal original, user.updated_at
  end

  test "attaches a picture for a user without an external url" do
    user = create :user, version: 3
    user.avatar.purge

    User::StoreExternalAvatar.(user.reload, URL, png_bytes)

    assert user.reload.avatar.attached?
    assert_equal "image/png", user.avatar.content_type
    assert_operator user.version, :>, 3
  end

  test "never replaces an avatar attached since the user was loaded" do
    user = create :user, :external_avatar_url
    User.find(user.id).avatar.attach(io: StringIO.new(png_bytes), filename: "uploaded.png", content_type: "image/png")

    User::StoreExternalAvatar.(user, URL, jpeg_bytes)

    user.reload
    assert_equal "image/png", user.avatar.content_type
    assert_equal png_bytes, user.avatar.download
    assert_nil user.attributes['avatar_url']
  end

  test "skips GitHub identicons" do
    user = create :user, :external_avatar_url, version: 3

    User::StoreExternalAvatar.(user, URL, identicon_bytes)

    user.reload
    refute user.avatar.attached?
    assert_nil user.attributes['avatar_url']
    assert_operator user.version, :>, 3
  end

  test "keeps a 420x420 picture with more than two colours" do
    user = create :user, :external_avatar_url

    User::StoreExternalAvatar.(user, URL, identicon_bytes(extra_colour: true))

    assert user.reload.avatar.attached?
  end

  test "drops the external url when the image has gone" do
    user = create :user, :external_avatar_url, version: 3

    User::StoreExternalAvatar.(user, URL, nil)

    user.reload
    refute user.avatar.attached?
    assert_nil user.attributes['avatar_url']
    assert_operator user.version, :>, 3
  end

  test "drops the external url when it isn't an image we accept" do
    user = create :user, :external_avatar_url

    User::StoreExternalAvatar.(user, URL, '<svg xmlns="http://www.w3.org/2000/svg"></svg>')

    user.reload
    refute user.avatar.attached?
    assert_nil user.attributes['avatar_url']
  end

  test "leaves Gravatar avatars alone" do
    user = create :user, :external_avatar_url
    gravatar = "https://secure.gravatar.com/avatar/b932b1e5a3e8299878e579f51f49b84a"
    user.update_column(:avatar_url, gravatar)

    User::StoreExternalAvatar.(user, gravatar, jpeg_bytes)

    user.reload
    refute user.avatar.attached?
    assert_equal gravatar, user.attributes['avatar_url']
  end

  private
  def png_bytes = File.binread(Rails.root.join("app", "images", "favicon.png"))

  def jpeg_bytes
    @jpeg_bytes ||= File.binread(
      ImageProcessing::Vips.source(Rails.root.join("app", "images", "favicon.png")).convert("jpg").().path
    )
  end

  # The same layout as GitHub's: blocks of one colour on #f0f0f0, at 420x420.
  def identicon_bytes(extra_colour: false)
    image = (Vips::Image.black(420, 420, bands: 3) + [240, 240, 240]).cast(:uchar)
    image = image.draw_rect([121, 175, 204], 35, 35, 70, 70, fill: true)
    image = image.draw_rect([121, 175, 204], 315, 35, 70, 70, fill: true)
    image = image.draw_rect([10, 20, 30], 175, 175, 70, 70, fill: true) if extra_colour
    image.write_to_buffer(".png")
  end
end
