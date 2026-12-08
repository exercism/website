require "test_helper"

class User::CopyExternalAvatarTest < ActiveSupport::TestCase
  URL = "https://avatars.githubusercontent.com/u/5624255?v=4".freeze

  test "copies the avatar into storage and drops the external url" do
    user = create :user, :external_avatar_url, version: 3
    stub_request(:get, URL).to_return(body: png_bytes)

    User::CopyExternalAvatar.(user, URL)

    user.reload
    assert user.avatar.attached?
    assert_equal png_bytes, user.avatar.download
    assert_nil user.attributes['avatar_url']
    assert_operator user.version, :>, 3
  end

  test "never replaces an uploaded avatar" do
    user = create :user, version: 3
    original = user.avatar.download

    User::CopyExternalAvatar.(user, URL)

    assert_equal original, user.reload.avatar.download
    assert_equal 3, user.version
  end

  test "drops the external url when the image has gone" do
    user = create :user, :external_avatar_url
    stub_request(:get, URL).to_return(status: 404)

    User::CopyExternalAvatar.(user, URL)

    user.reload
    refute user.avatar.attached?
    assert_nil user.attributes['avatar_url']
  end

  test "raises and keeps the external url when rate limited, so the job is retried" do
    user = create :user, :external_avatar_url
    original = user.attributes['avatar_url']
    stub_request(:get, URL).to_return(status: 429)

    assert_raises User::DownloadExternalAvatar::FailedError do
      User::CopyExternalAvatar.(user, URL)
    end

    assert_equal original, user.reload.attributes['avatar_url']
  end

  private
  def png_bytes = File.binread(Rails.root.join("app", "images", "favicon.png"))
end
