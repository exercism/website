require "test_helper"

class UploadedImage::FetchRemoteTest < ActiveSupport::TestCase
  PNG = File.binread(Rails.root.join("app", "images", "favicon.png"))
  PUBLIC_ADDRESS = "93.184.216.34".freeze

  test "downloads an image as an uploaded file" do
    stub_public_dns
    stub_request(:get, "https://img.example.com/pics/cat.png").to_return(body: PNG, headers: { "Content-Type" => "image/png" })

    file = UploadedImage::FetchRemote.("https://img.example.com/pics/cat.png")

    assert_equal "cat.png", file.original_filename
    assert_equal "image/png", file.content_type
    assert_equal PNG, file.read
  end

  test "accepts SVG, which UploadedImage::Create turns into a PNG" do
    stub_public_dns
    stub_request(:get, "https://img.example.com/logo.svg").to_return(body: "<svg/>",
      headers: { "Content-Type" => "image/svg+xml; charset=utf-8" })

    file = UploadedImage::FetchRemote.("https://img.example.com/logo.svg")

    assert_equal "image/svg+xml", file.content_type
  end

  test "follows a redirect to another public host" do
    stub_public_dns
    Resolv.stubs(:getaddresses).with("cdn.example.org").returns(["93.184.216.35"])
    stub_request(:get, "https://img.example.com/old.png").to_return(status: 302,
      headers: { "Location" => "https://cdn.example.org/new.png" })
    stub_request(:get, "https://cdn.example.org/new.png").to_return(body: PNG, headers: { "Content-Type" => "image/png" })

    file = UploadedImage::FetchRemote.("https://img.example.com/old.png")

    assert_equal "new.png", file.original_filename
  end

  test "follows a relative redirect" do
    stub_public_dns
    stub_request(:get, "https://img.example.com/old.png").to_return(status: 301, headers: { "Location" => "/new.png" })
    stub_request(:get, "https://img.example.com/new.png").to_return(body: PNG, headers: { "Content-Type" => "image/png" })

    assert_equal "new.png", UploadedImage::FetchRemote.("https://img.example.com/old.png").original_filename
  end

  test "refuses a URL that is not http or https" do
    ["ftp://img.example.com/a.png", "file:///etc/passwd", "data:image/png;base64,AAAA", "javascript:alert(1)", "not a url",
     ""].each do |url|
      assert_refused(url, "not an http or https URL", "invalid URL")
    end
  end

  test "refuses ports other than 80 and 443" do
    assert_refused("https://img.example.com:6379/a.png", "port not allowed")
    assert_refused("http://img.example.com:8080/a.png", "port not allowed")
  end

  test "refuses addresses that are not public, whether written as an address or found by a lookup" do
    Resolv.stubs(:getaddresses).with("localhost").returns(["127.0.0.1"])
    {
      "127.0.0.1" => "http://127.0.0.1/a.png",
      "loopback name" => "http://localhost/a.png",
      "10.0.0.5" => "http://10.0.0.5/a.png",
      "172.16.0.1" => "http://172.16.0.1/a.png",
      "192.168.1.1" => "http://192.168.1.1/a.png",
      "metadata" => "http://169.254.169.254/latest/meta-data/",
      "this network" => "http://0.0.0.0/a.png",
      "carrier-grade NAT" => "http://100.64.0.1/a.png",
      "IPv6 loopback" => "http://[::1]/a.png",
      "IPv6 unspecified" => "http://[::]/a.png",
      "IPv6 unique local" => "http://[fd00::1]/a.png",
      "IPv6 link-local" => "http://[fe80::1]/a.png",
      "IPv4 inside IPv6" => "http://[::ffff:127.0.0.1]/a.png",
      "IPv4 metadata inside IPv6" => "http://[::ffff:169.254.169.254]/a.png"
    }.each do |name, url|
      assert_refused(url, "the host is not on the public internet", message: name)
    end
  end

  test "refuses a name when any of its addresses is private" do
    Resolv.stubs(:getaddresses).with("mixed.example.com").returns([PUBLIC_ADDRESS, "10.0.0.1"])

    assert_refused("https://mixed.example.com/a.png", "the host is not on the public internet")
  end

  test "refuses a name that does not resolve" do
    Resolv.stubs(:getaddresses).with("nowhere.example.com").returns([])

    assert_refused("https://nowhere.example.com/a.png", "could not resolve the host")
  end

  test "connects to the address that it checked" do
    stub_public_dns
    Net::HTTP.any_instance.expects(:ipaddr=).with(PUBLIC_ADDRESS)
    stub_request(:get, "https://img.example.com/a.png").to_return(body: PNG, headers: { "Content-Type" => "image/png" })

    UploadedImage::FetchRemote.("https://img.example.com/a.png")
  end

  test "refuses a redirect to a private address, and doesn't request it" do
    stub_public_dns
    stub_request(:get, "https://img.example.com/a.png").to_return(status: 302,
      headers: { "Location" => "http://169.254.169.254/latest/meta-data/" })

    assert_raises(UploadedImage::FetchRemote::Error) { UploadedImage::FetchRemote.("https://img.example.com/a.png") }
    assert_not_requested :get, "http://169.254.169.254/latest/meta-data/"
  end

  test "refuses a redirect to a name that resolves to a private address" do
    stub_public_dns
    Resolv.stubs(:getaddresses).with("evil.example.net").returns(["127.0.0.1"])
    stub_request(:get, "https://img.example.com/a.png").to_return(status: 302,
      headers: { "Location" => "https://evil.example.net/a.png" })

    assert_raises(UploadedImage::FetchRemote::Error) { UploadedImage::FetchRemote.("https://img.example.com/a.png") }
    assert_not_requested :get, "https://evil.example.net/a.png"
  end

  test "refuses a redirect to another scheme" do
    stub_public_dns
    stub_request(:get, "https://img.example.com/a.png").to_return(status: 302, headers: { "Location" => "file:///etc/passwd" })

    assert_raises(UploadedImage::FetchRemote::Error) { UploadedImage::FetchRemote.("https://img.example.com/a.png") }
  end

  test "refuses a redirect to a malformed address" do
    stub_public_dns
    stub_request(:get, "https://img.example.com/a.png").to_return(status: 302, headers: { "Location" => "http://exa mple.com/x" })

    assert_refused("https://img.example.com/a.png", "invalid redirect")
  end

  test "refuses a response it can't read" do
    stub_public_dns
    stub_request(:get, "https://img.example.com/a.png").to_raise(Net::HTTPBadResponse)

    assert_raises(UploadedImage::FetchRemote::Error) { UploadedImage::FetchRemote.("https://img.example.com/a.png") }
  end

  test "stops after three redirects" do
    stub_public_dns
    stub_request(:get, %r{https://img\.example\.com/hop\d}).to_return(status: 302, headers: { "Location" => "/hop2" })

    assert_refused("https://img.example.com/hop1", "too many redirects")
    assert_requested :get, %r{https://img\.example\.com/hop}, times: 4
  end

  test "refuses a type that is not an accepted image" do
    stub_public_dns
    ["text/html", "application/octet-stream", "image/tiff", ""].each do |type|
      stub_request(:get, "https://img.example.com/a.png").to_return(body: PNG, headers: { "Content-Type" => type })

      assert_raises(UploadedImage::FetchRemote::Error, type) { UploadedImage::FetchRemote.("https://img.example.com/a.png") }
    end
  end

  test "refuses a file that its headers say is too big, without reading it" do
    stub_public_dns
    stub_request(:get, "https://img.example.com/a.png").to_return(
      body: "x", headers: { "Content-Type" => "image/png", "Content-Length" => (UploadedImage::MAX_SIZE + 1).to_s }
    )

    assert_refused("https://img.example.com/a.png", "the image is too big")
  end

  test "gives up when the whole fetch takes too long, even if each step is quick" do
    stub_public_dns
    stub_request(:get, "https://img.example.com/a.png").to_return do
      sleep 1
      { body: PNG, headers: { "Content-Type" => "image/png" } }
    end

    original = UploadedImage::FetchRemote::TOTAL_TIMEOUT
    silence_warnings { UploadedImage::FetchRemote.const_set(:TOTAL_TIMEOUT, 0.1) }
    assert_refused("https://img.example.com/a.png", "the download took too long")
  ensure
    silence_warnings { UploadedImage::FetchRemote.const_set(:TOTAL_TIMEOUT, original) }
  end

  test "stops reading a file that grows past the limit, whatever its headers say" do
    stub_public_dns
    stub_request(:get, "https://img.example.com/a.png").to_return(
      body: "x" * (UploadedImage::MAX_SIZE + 1), headers: { "Content-Type" => "image/png" }
    )

    assert_refused("https://img.example.com/a.png", "the image is too big")
  end

  test "refuses an error response" do
    stub_public_dns
    stub_request(:get, "https://img.example.com/a.png").to_return(status: 404)

    assert_refused("https://img.example.com/a.png", "the server answered 404")
  end

  test "fails on a timeout" do
    stub_public_dns
    stub_request(:get, "https://img.example.com/a.png").to_timeout

    assert_refused("https://img.example.com/a.png", "could not download the image")
  end

  test "fails on a refused connection" do
    stub_public_dns
    stub_request(:get, "https://img.example.com/a.png").to_raise(Errno::ECONNREFUSED)

    assert_refused("https://img.example.com/a.png", "could not download the image")
  end

  private
  def stub_public_dns = Resolv.stubs(:getaddresses).with("img.example.com").returns([PUBLIC_ADDRESS])

  def assert_refused(url, *reasons, message: url)
    error = assert_raises(UploadedImage::FetchRemote::Error, message) { UploadedImage::FetchRemote.(url) }
    assert(reasons.any? { |reason| error.message.start_with?(reason) }, "#{message}: #{error.message}")
  end
end
