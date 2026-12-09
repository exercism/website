require "test_helper"

class User::RetrieveAvatarTest < ActiveSupport::TestCase
  SVG = '<svg xmlns="http://www.w3.org/2000/svg"></svg>'.freeze

  def png_bytes = File.binread(Rails.root.join("app", "images", "favicon.png"))

  test "returns an attached avatar" do
    user = create :user

    data, content_type = User::RetrieveAvatar.(user)

    assert_equal "image/png", content_type
    assert_equal png_bytes, data
  end

  test "returns the placeholder for an attached avatar in another format" do
    user = create :user
    attach_svg_avatar!(user)
    stub_placeholder

    data, content_type = User::RetrieveAvatar.(User.find(user.id))

    assert_equal "image/svg+xml", content_type
    assert_equal "placeholder", data
  end

  test "returns an external avatar" do
    user = create :user, :external_avatar_url
    stub_request(:get, user.attributes['avatar_url']).to_return(
      body: png_bytes, headers: { 'Content-Type' => 'image/png' }
    )

    data, content_type = User::RetrieveAvatar.(user)

    assert_equal "image/png", content_type
    assert_equal png_bytes, data
  end

  test "returns the placeholder for an external avatar in another format" do
    stub_placeholder

    %w[image/svg+xml text/html].each do |external_content_type|
      user = create :user, :external_avatar_url
      stub_request(:get, user.attributes['avatar_url']).to_return(
        body: SVG, headers: { 'Content-Type' => external_content_type }
      )

      data, content_type = User::RetrieveAvatar.(user)

      assert_equal "image/svg+xml", content_type
      assert_equal "placeholder", data
    end
  end

  test "stores an external avatar it fetches" do
    user = create :user, :external_avatar_url, version: 3
    stub = stub_request(:get, user.attributes['avatar_url']).to_return(body: png_bytes)

    User::RetrieveAvatar.(user)
    data, content_type = User::RetrieveAvatar.(User.find(user.id))

    assert_equal "image/png", content_type
    assert_equal png_bytes, data
    assert_requested stub, times: 1
    user.reload
    assert user.avatar.attached?
    assert_nil user.attributes['avatar_url']
    assert_operator user.version, :>, 3
  end

  test "returns the placeholder for an identicon and drops it" do
    user = create :user, :external_avatar_url
    identicon = (Vips::Image.black(420, 420, bands: 3) + [240, 240, 240]).cast(:uchar).
      draw_rect([121, 175, 204], 35, 35, 70, 70, fill: true).write_to_buffer(".png")
    stub_request(:get, user.attributes['avatar_url']).to_return(body: identicon)
    stub_placeholder

    data, = User::RetrieveAvatar.(user)

    assert_equal "placeholder", data
    user.reload
    refute user.avatar.attached?
    assert_nil user.attributes['avatar_url']
  end

  test "returns the placeholder and drops the external url when the image has gone" do
    user = create :user, :external_avatar_url
    stub_request(:get, user.attributes['avatar_url']).to_return(status: 404)
    stub_placeholder

    data, = User::RetrieveAvatar.(user)

    assert_equal "placeholder", data
    assert_nil user.reload.attributes['avatar_url']
  end

  test "raises and changes nothing when the host may recover" do
    [403, 429, 503].each do |status|
      user = create :user, :external_avatar_url, version: 3
      original = user.attributes['avatar_url']
      stub_request(:get, original).to_return(status:)

      assert_raises User::DownloadExternalAvatar::FailedError do
        User::RetrieveAvatar.(user)
      end

      user.reload
      refute user.avatar.attached?
      assert_equal original, user.attributes['avatar_url']
      assert_equal 3, user.version
    end
  end

  test "returns the avatar even if storing it fails" do
    user = create :user, :external_avatar_url
    stub_request(:get, user.attributes['avatar_url']).to_return(body: png_bytes)
    User::StoreExternalAvatar.stubs(:call).raises(ActiveRecord::LockWaitTimeout)
    Sentry.expects(:capture_exception).once

    data, content_type = User::RetrieveAvatar.(user)

    assert_equal "image/png", content_type
    assert_equal png_bytes, data
  end

  test "returns a variant of an attached avatar" do
    user = create :user

    data, content_type = User::RetrieveAvatar.(user, variant: :thumb)

    assert_equal "image/png", content_type
    assert_equal([200, 200], Vips::Image.new_from_buffer(data, "").then { |i| [i.width, i.height] })
  end

  test "returns the placeholder when there is no avatar" do
    user = create :user, :external_avatar_url
    user.update_column(:avatar_url, nil)
    stub_placeholder

    data, content_type = User::RetrieveAvatar.(user.reload)

    assert_equal "image/svg+xml", content_type
    assert_equal "placeholder", data
  end

  private
  def stub_placeholder
    stub_request(:get, User::RetrieveAvatar.placeholder_url).to_return(
      body: "placeholder", headers: { 'Content-Type' => 'image/svg+xml' }
    )
  end

  # Older avatars may predate the format check, so attach one directly.
  def attach_svg_avatar!(user)
    user.avatar.purge
    blob = ActiveStorage::Blob.create_and_upload!(
      io: StringIO.new(SVG), filename: "avatar.svg", content_type: "image/svg+xml"
    )
    ActiveStorage::Attachment.create!(record: user, name: "avatar", blob:)
  end
end
