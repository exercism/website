class LinkTitle::FetchForContent
  include Mandate

  queue_as :background

  MAX_LINKS = 10
  LINK = %r{https?://|www\.}i

  initialize_with :record

  def self.defer(record, ...)
    return unless record.content_markdown.match?(LINK)

    super
  end

  def call
    return if record.content_markdown.blank?
    return if urls.empty?

    fetched = urls.map { |url| LinkTitle::Fetch.(url) }
    record.render_content_html! if fetched.any?
  end

  private
  # Find the links in a fresh render, because the stored HTML already shows the titles we had,
  # and those titles may be due to be fetched again.
  memoize
  def urls
    html = Markdown::Parse.(record.content_markdown, strict: true, autolink: true)
    Markdown::RetrieveBareLinks.(Loofah.fragment(html)).map { |link| link["href"] }.uniq.
      select { |url| LinkTitle.fetchable?(url) }.first(MAX_LINKS)
  end
end
