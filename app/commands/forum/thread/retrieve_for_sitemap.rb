# One of the forum's thread sitemaps: the threads a signed-out visitor can find
# in the lists, in id order, PER_SITEMAP at a time. Each is
# [thread, number of pages], counting the posts on each page as a signed-out
# visitor sees them, so the sitemap can list every page of the thread.
class Forum::Thread::RetrieveForSitemap
  include Mandate

  # A sitemap can hold 50,000 URLs, and a long thread has several pages.
  PER_SITEMAP = 10_000

  initialize_with :page

  def self.num_sitemaps = (Forum::Thread.listed_for(nil).count / PER_SITEMAP.to_f).ceil

  def call
    threads.map { |thread| [thread, [(posts_counts.fetch(thread.id, 0) / Forum::Post::PER_PAGE.to_f).ceil, 1].max] }
  end

  private
  memoize
  def threads
    Forum::Thread.listed_for(nil).order(:id).
      offset((page.to_i - 1) * PER_SITEMAP).limit(PER_SITEMAP).
      select(:id, :slug, :last_posted_at).to_a
  end

  memoize
  def posts_counts = Forum::Post.listed_for(nil).where(thread_id: threads.map(&:id)).group(:thread_id).count
end
