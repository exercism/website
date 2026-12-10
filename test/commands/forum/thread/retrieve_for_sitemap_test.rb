require "test_helper"

class Forum::Thread::RetrieveForSitemapTest < ActiveSupport::TestCase
  test "splits the threads a signed-out visitor can find into sitemaps" do
    assert_equal 0, Forum::Thread::RetrieveForSitemap.num_sitemaps

    create :forum_thread
    assert_equal 1, Forum::Thread::RetrieveForSitemap.num_sitemaps

    Forum::Thread.stubs(:listed_for).with(nil).returns(stub(count: Forum::Thread::RetrieveForSitemap::PER_SITEMAP + 1))
    assert_equal 2, Forum::Thread::RetrieveForSitemap.num_sitemaps
  end
end
