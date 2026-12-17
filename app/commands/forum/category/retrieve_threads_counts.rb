class Forum::Category::RetrieveThreadsCounts
  include Mandate

  CACHE_KEY = "forum:category-threads-counts".freeze

  def call
    Rails.cache.fetch(CACHE_KEY, expires_in: 1.minute) do
      Forum::Thread.listed.group(:category).count.to_h { |category, count| [category&.key, count] }.compact
    end
  end
end
