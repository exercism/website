require "test_helper"

class LinkTitle::FetchTest < ActiveSupport::TestCase
  test "keeps the title it fetched" do
    LinkTitle::FetchRemote.expects(:call).with("https://example.com/a").returns("A page")

    assert LinkTitle::Fetch.("https://example.com/a")
    assert_equal "A page", LinkTitle.find_by(url: "https://example.com/a").title
  end

  test "keeps a failure, so it isn't fetched again straight away" do
    LinkTitle::FetchRemote.expects(:call).once.raises(LinkTitle::FetchRemote::Error, "nope")

    assert LinkTitle::Fetch.("https://example.com/a")
    refute LinkTitle::Fetch.("https://example.com/a")
    assert_nil LinkTitle.find_by(url: "https://example.com/a").title
  end

  test "fetches a failure again after a day, and a title after a month" do
    failed = create :link_title, title: nil, fetched_at: 25.hours.ago
    old = create :link_title, fetched_at: 31.days.ago
    recent = create :link_title, fetched_at: 29.days.ago
    LinkTitle::FetchRemote.expects(:call).with(failed.url).returns("Back")
    LinkTitle::FetchRemote.expects(:call).with(old.url).returns("New")
    LinkTitle::FetchRemote.expects(:call).with(recent.url).never

    [failed, old, recent].each { |row| LinkTitle::Fetch.(row.url) }

    assert_equal %w[Back New], [failed.reload.title, old.reload.title]
  end

  test "keeps the old title if the page can't be read this time" do
    row = create :link_title, title: "Old", fetched_at: 31.days.ago
    LinkTitle::FetchRemote.expects(:call).raises(LinkTitle::FetchRemote::Error, "down")

    LinkTitle::Fetch.(row.url)

    assert_equal "Old", row.reload.title
    assert_in_delta Time.current, row.fetched_at, 5
  end

  test "never fetches our own pages or addresses that aren't on the web" do
    LinkTitle::FetchRemote.expects(:call).never

    ["https://exercism.org/tracks", "https://forum.exercism.org/t/x/1", "ftp://example.com/a",
     "https://example.com/#{'a' * LinkTitle::MAX_URL_LENGTH}"].each do |url|
      refute LinkTitle::Fetch.(url)
    end
    assert_equal 0, LinkTitle.count
  end
end
