require "test_helper"

class User::DownloadExternalAvatarTest < ActiveSupport::TestCase
  URL = "https://avatars.githubusercontent.com/u/5624255?v=4".freeze

  test "returns the image" do
    stub_request(:get, URL).to_return(body: "image")

    assert_equal "image", User::DownloadExternalAvatar.(URL)
  end

  test "follows redirects" do
    stub_request(:get, URL).to_return(status: 302, headers: { 'Location' => "https://example.com/avatar.png" })
    stub_request(:get, "https://example.com/avatar.png").to_return(body: "image")

    assert_equal "image", User::DownloadExternalAvatar.(URL)
  end

  test "returns nil when the image has gone" do
    [404, 410].each do |status|
      stub_request(:get, URL).to_return(status:)

      assert_nil User::DownloadExternalAvatar.(URL)
    end
  end

  test "returns nil for a url that can't be fetched" do
    assert_nil User::DownloadExternalAvatar.("not a url")
    assert_nil User::DownloadExternalAvatar.("ftp://example.com/avatar.png")
  end

  test "raises when rate limited or the host fails" do
    [403, 429, 500, 502].each do |status|
      stub_request(:get, URL).to_return(status:)

      assert_raises User::DownloadExternalAvatar::FailedError do
        User::DownloadExternalAvatar.(URL)
      end
    end
  end

  test "raises when the host can't be reached" do
    stub_request(:get, URL).to_timeout

    assert_raises User::DownloadExternalAvatar::FailedError do
      User::DownloadExternalAvatar.(URL)
    end
  end

  test "gives up after two seconds" do
    stub_request(:get, URL).to_return do
      sleep 5
      { body: "image" }
    end

    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    assert_raises User::DownloadExternalAvatar::FailedError do
      User::DownloadExternalAvatar.(URL)
    end

    assert_in_delta 2, Process.clock_gettime(Process::CLOCK_MONOTONIC) - started, 0.5
  end
end
