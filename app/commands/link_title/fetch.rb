# Fetches the title of a page on another site and keeps it in LinkTitle, unless
# it was fetched recently. If a page that had a title can't be read this time,
# it keeps the title it had. Returns whether it fetched.
class LinkTitle::Fetch
  include Mandate

  initialize_with :url

  def call
    return false unless LinkTitle.fetchable?(url)
    return false if LinkTitle.fresh.exists?(url:)

    title = fetch_title
    row = { url:, fetched_at: Time.current }
    row[:title] = title if title
    LinkTitle.upsert(row, unique_by: :url, update_only: row.keys - [:url])
    true
  end

  private
  def fetch_title
    LinkTitle::FetchRemote.(url)
  rescue LinkTitle::FetchRemote::Error => e
    Rails.logger.info("Link title for #{url}: #{e.message}")
    nil
  end
end
