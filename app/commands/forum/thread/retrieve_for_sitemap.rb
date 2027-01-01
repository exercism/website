class Forum::Thread::RetrieveForSitemap
  include Mandate

  # Keep each sitemap well under the 50,000 URL limit, because a long thread has several pages.
  PER_SITEMAP = 10_000

  initialize_with :page

  def self.num_sitemaps = (Forum::Thread.listed_for(nil).count / PER_SITEMAP.to_f).ceil

  def call
    threads.map { |thread| [thread, [(thread.posts_count / Forum::Post::PER_PAGE.to_f).ceil, 1].max] }
  end

  private
  memoize
  def threads
    Forum::Thread.listed_for(nil).order(:id).
      offset((page.to_i - 1) * PER_SITEMAP).limit(PER_SITEMAP).
      select(:id, :slug, :last_posted_at, :posts_count).to_a
  end
end
