require 'test_helper'

class User::AvatarDataUriTest < ActiveSupport::TestCase
  PNG_MAGIC_BYTES = "\x89PNG".b.freeze

  # A real PNG, so the thumbnailing pipeline has something it can actually decode.
  def png_bytes = File.binread(Rails.root.join("app", "images", "favicon.png"))

  test "inlines an attached avatar as a png data uri" do
    data_uri = User::AvatarDataUri.(create(:user))

    assert data_uri.start_with?("data:image/png;base64,")
    refute_empty Base64.strict_decode64(data_uri.split(',').last)
  end

  test "inlines an external avatar url as a png data uri" do
    # These users have no attachment - the bytes live on a third party, and we
    # fetch them here so that the generator's Lambda never has to.
    user = create :user, :external_avatar_url
    stub_request(:get, user.attributes['avatar_url']).to_return(
      body: png_bytes, headers: { 'Content-Type' => 'image/png' }
    )

    data_uri = User::AvatarDataUri.(user)

    assert data_uri.start_with?("data:image/png;base64,")
    assert Base64.strict_decode64(data_uri.split(',').last).start_with?(PNG_MAGIC_BYTES)
  end

  test "converts a non-png external avatar to png" do
    # satori sniffs magic bytes and ignores the data uri's mime label, so the
    # bytes themselves have to be a png regardless of what was uploaded.
    user = create :user, :external_avatar_url
    jpeg = ImageProcessing::Vips.source(Rails.root.join("app", "images", "favicon.png")).convert("jpg").()
    stub_request(:get, user.attributes['avatar_url']).to_return(
      body: File.binread(jpeg.path), headers: { 'Content-Type' => 'image/jpeg' }
    )

    data_uri = User::AvatarDataUri.(user)

    assert Base64.strict_decode64(data_uri.split(',').last).start_with?(PNG_MAGIC_BYTES)
  end

  test "stores the external avatar the first time, so later renders don't fetch it" do
    user = create :user, :external_avatar_url
    stub = stub_request(:get, user.attributes['avatar_url']).to_return(
      body: png_bytes, headers: { 'Content-Type' => 'image/png' }
    )

    3.times { User::AvatarDataUri.(User.find(user.id)) }

    assert_requested stub, times: 1
    assert user.reload.avatar.attached?
  end

  test "returns nil without reporting when the external avatar can't be fetched" do
    user = create :user, :external_avatar_url
    Sentry.expects(:capture_exception).never

    stub_request(:get, user.attributes['avatar_url']).to_timeout
    assert_nil User::AvatarDataUri.(user)

    [403, 429, 500].each do |status|
      stub_request(:get, user.attributes['avatar_url']).to_return(status:)
      assert_nil User::AvatarDataUri.(User.find(user.id))
    end
  end

  test "returns nil when the external avatar is not an image" do
    user = create :user, :external_avatar_url
    stub_request(:get, user.attributes['avatar_url']).to_return(
      body: "<html>Not found</html>", headers: { 'Content-Type' => 'text/html' }
    )
    stub_request(:get, User::RetrieveAvatar.placeholder_url).to_return(
      body: "placeholder", headers: { 'Content-Type' => 'image/svg+xml' }
    )

    assert_nil User::AvatarDataUri.(user)
  end

  test "uses the thumb variant of an uploaded avatar, whatever its format" do
    user = create :user
    user.avatar.purge
    tiff = ImageProcessing::Vips.source(Rails.root.join("app", "images", "favicon.png")).convert("tif").()
    blob = ActiveStorage::Blob.create_and_upload!(io: File.open(tiff.path), filename: "avatar.tif", content_type: "image/tiff")
    ActiveStorage::Attachment.create!(record: user, name: "avatar", blob:)

    data_uri = User::AvatarDataUri.(User.find(user.id))

    png = Base64.strict_decode64(data_uri.split(',').last)
    assert png.start_with?(PNG_MAGIC_BYTES)
    assert_equal([200, 200], Vips::Image.new_from_buffer(png, "").then { |i| [i.width, i.height] })
  end

  test "returns nil when there is no avatar at all" do
    # The generator draws its own placeholder circle when it has no avatar, so
    # there is nothing to gain from inlining a placeholder here.
    user = create :user, :external_avatar_url
    user.update_column(:avatar_url, nil)

    assert_nil User::AvatarDataUri.(user.reload)
  end

  test "returns nil rather than raising when the variant cannot be produced" do
    # A broken avatar must degrade to the avatar_url fallback, never fail the
    # render it is part of.
    user = create :user
    user.avatar.stubs(:variant).raises(StandardError.new("could not process"))

    Sentry.expects(:capture_exception).once

    assert_nil User::AvatarDataUri.(user)
  end
end
