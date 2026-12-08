require "test_helper"

class User::CopyExternalAvatarTest < ActiveSupport::TestCase
  URL = "https://avatars.githubusercontent.com/u/5624255?v=4".freeze

  test "copies the avatar into storage and drops the external url" do
    user = create :user, :external_avatar_url, version: 3
    stub_image(jpeg_bytes, "image/jpeg")

    User::CopyExternalAvatar.(user, URL)

    user.reload
    assert user.avatar.attached?
    assert_equal "image/jpeg", user.avatar.content_type
    assert_equal jpeg_bytes, user.avatar.download
    assert_nil user.attributes['avatar_url']
    assert_operator user.version, :>, 3
  end

  test "copies the avatar of a user without an external url" do
    user = create :user, version: 3
    user.avatar.purge
    stub_image(png_bytes, "image/png")

    User::CopyExternalAvatar.(user.reload, URL)

    assert user.reload.avatar.attached?
    assert_equal "image/png", user.avatar.content_type
    assert_operator user.version, :>, 3
  end

  test "trusts the bytes over the content type header" do
    user = create :user, :external_avatar_url
    stub_image(jpeg_bytes, "application/octet-stream")

    User::CopyExternalAvatar.(user, URL)

    assert_equal "image/jpeg", user.reload.avatar.content_type
  end

  test "never replaces an uploaded avatar" do
    user = create :user, version: 3
    original = user.avatar.download

    User::CopyExternalAvatar.(user, URL)

    assert_equal original, user.reload.avatar.download
    assert_equal 3, user.version
  end

  test "skips GitHub identicons" do
    user = create :user, :external_avatar_url, version: 3
    stub_image(identicon_bytes, "image/png")

    User::CopyExternalAvatar.(user, URL)

    user.reload
    refute user.avatar.attached?
    assert_nil user.attributes['avatar_url']
    assert_operator user.version, :>, 3
  end

  test "keeps a 420x420 picture with more than two colours" do
    user = create :user, :external_avatar_url
    stub_image(identicon_bytes(extra_colour: true), "image/png")

    User::CopyExternalAvatar.(user, URL)

    assert user.reload.avatar.attached?
  end

  test "drops the external url when the image has gone" do
    user = create :user, :external_avatar_url
    stub_request(:get, URL).to_return(status: 404)

    User::CopyExternalAvatar.(user, URL)

    user.reload
    refute user.avatar.attached?
    assert_nil user.attributes['avatar_url']
  end

  test "drops the external url when it isn't an image we accept" do
    user = create :user, :external_avatar_url
    stub_image('<svg xmlns="http://www.w3.org/2000/svg"></svg>', "image/svg+xml")

    User::CopyExternalAvatar.(user, URL)

    user.reload
    refute user.avatar.attached?
    assert_nil user.attributes['avatar_url']
  end

  test "drops a url that can't be fetched" do
    user = create :user, :external_avatar_url

    User::CopyExternalAvatar.(user, "not a url")

    assert_nil user.reload.attributes['avatar_url']
  end

  test "drops the external url when the image is marked as removed" do
    user = create :user, :external_avatar_url
    stub_request(:get, URL).to_return(status: 410)

    User::CopyExternalAvatar.(user, URL)

    assert_nil user.reload.attributes['avatar_url']
  end

  test "raises and keeps the external url when rate limited" do
    user = create :user, :external_avatar_url
    original = user.attributes['avatar_url']

    [429, 403].each do |status|
      stub_request(:get, URL).to_return(status:)

      assert_raises OpenURI::HTTPError do
        User::CopyExternalAvatar.(user, URL)
      end

      assert_equal original, user.reload.attributes['avatar_url']
    end
  end

  test "raises and keeps the external url when the host fails" do
    user = create :user, :external_avatar_url
    original = user.attributes['avatar_url']
    stub_request(:get, URL).to_return(status: 502)

    assert_raises OpenURI::HTTPError do
      User::CopyExternalAvatar.(user, URL)
    end

    assert_equal original, user.reload.attributes['avatar_url']
  end

  test "leaves Gravatar avatars alone" do
    user = create :user, :external_avatar_url
    gravatar = "https://secure.gravatar.com/avatar/b932b1e5a3e8299878e579f51f49b84a"
    user.update_column(:avatar_url, gravatar)

    User::CopyExternalAvatar.(user, gravatar)

    user.reload
    refute user.avatar.attached?
    assert_equal gravatar, user.attributes['avatar_url']
  end

  private
  def stub_image(body, content_type)
    stub_request(:get, URL).to_return(body:, headers: { 'Content-Type' => content_type })
  end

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
