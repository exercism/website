# The title of a page on another site that a post or a message links to, as
# LinkTitle::Fetch last found it. A fetch that found no title is kept too, with
# a nil title, so the same address isn't fetched again for a while.
class LinkTitle < ApplicationRecord
  # Longer addresses keep showing as they are, so the unique index stays small.
  MAX_URL_LENGTH = 2000
  MAX_TITLE_LENGTH = 150

  REFRESH_AFTER = 30.days
  RETRY_AFTER = 1.day

  # Imported threads keep their ids, so a link to the old forum gets the thread's title.
  DISCOURSE_HOST = "forum.exercism.org".freeze

  scope :fresh, lambda {
    where.not(title: nil).where(fetched_at: REFRESH_AFTER.ago..).or(where(title: nil, fetched_at: RETRY_AFTER.ago..))
  }

  # A link to one of our own sites gets its title from our data (see
  # Markdown::RetrieveExercismLinkTitles), and is never fetched.
  def self.exercism_url?(url)
    host = web_uri(url)&.host.to_s.downcase
    host == UploadedImage.own_host.downcase || host == "exercism.org" || host.end_with?(".exercism.org") ||
      host == "exercism.io" || host.end_with?(".exercism.io")
  end

  def self.fetchable?(url) = url.to_s.length <= MAX_URL_LENGTH && web_uri(url).present? && !exercism_url?(url)

  def self.web_uri(url)
    uri = URI.parse(url.to_s)
    uri if uri.is_a?(URI::HTTP) && uri.host.present?
  rescue URI::InvalidURIError
    nil
  end
  private_class_method :web_uri
end
