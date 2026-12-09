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

    error = assert_raises User::CopyExternalAvatar::RetryLater do
      User::CopyExternalAvatar.(user, URL)
    end

    assert_instance_of User::DownloadExternalAvatar::FailedError, error.cause
    assert_equal original, user.reload.attributes['avatar_url']
  end

  test "reports the download error once the job runs out of retries" do
    stub_request(:get, URL).to_return(status: 503)
    error = assert_raises(User::CopyExternalAvatar::RetryLater) { User::CopyExternalAvatar.(create(:user, avatar: nil), URL) }

    Sentry.expects(:capture_exception).with(error.cause)

    User::CopyExternalAvatar.report_retries_exhausted(error)
  end

  test "leaves other jobs' errors to Sidekiq and Sentry as before" do
    Sentry.expects(:capture_exception).never

    User::CopyExternalAvatar.report_retries_exhausted(User::DownloadExternalAvatar::FailedError.new("elsewhere"))
    User::CopyExternalAvatar.report_retries_exhausted(RuntimeError.new("other job"))
  end

  private
  def png_bytes = File.binread(Rails.root.join("app", "images", "favicon.png"))
end
