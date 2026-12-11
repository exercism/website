require "test_helper"

# UploadedImage::FetchRemoteTest covers the guards that both share.
class LinkTitle::FetchRemoteTest < ActiveSupport::TestCase
  test "reads the og:title" do
    stub_page(%(<html><head><title>Plain</title><meta property="og:title" content="  The  &amp; title "></head></html>))

    assert_equal "The & title", fetch
  end

  test "falls back to the title" do
    stub_page("<html><head><title>\n  A page\n</title></head><body></body></html>")

    assert_equal "A page", fetch
  end

  test "caps the title's length" do
    stub_page("<title>#{'x' * 500}</title>")

    assert_equal LinkTitle::MAX_TITLE_LENGTH, fetch.length
  end

  test "reads only the start of the page" do
    stub_page("<html><head>#{' ' * LinkTitle::FetchRemote::MAX_BYTES}<title>Too late</title></head></html>")

    assert_raises(LinkTitle::FetchRemote::Error) { fetch }
  end

  test "refuses a page with no title" do
    stub_page("<html><body>Hi</body></html>")

    assert_raises(LinkTitle::FetchRemote::Error) { fetch }
  end

  test "refuses anything that isn't HTML" do
    stub_page("<title>Not really</title>", type: "application/pdf")

    assert_raises(LinkTitle::FetchRemote::Error) { fetch }
  end

  test "refuses private addresses" do
    assert_raises(LinkTitle::FetchRemote::Error) { LinkTitle::FetchRemote.("http://169.254.169.254/latest/meta-data/") }
  end

  private
  def stub_page(body, type: "text/html; charset=utf-8")
    Resolv.stubs(:getaddresses).with("example.com").returns(["93.184.216.34"])
    stub_request(:get, "https://example.com/page").to_return(body:, headers: { "Content-Type" => type })
  end

  def fetch = LinkTitle::FetchRemote.("https://example.com/page")
end
