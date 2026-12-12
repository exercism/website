# Shows the title of the page in place of the address, for each link in a
# post's or a message's rendered HTML that shows its own address (see
# Markdown::RetrieveBareLinks). The address stays the link's href. Exercism's
# pages get their titles from our data (Markdown::RetrieveExercismLinkTitles),
# and other sites' pages from the titles that LinkTitle::FetchForContent
# fetched after the post or message was saved. Nothing is fetched here, so a
# link to another site shows its address until that job has run.
#
# This runs last, so nothing in a title becomes an emoji, a mention or math.
# A title is text, so the HTML escapes it.
class Markdown::ShowLinkTitles
  include Mandate

  initialize_with :html

  def call
    return html unless html.to_s.include?("<a")

    links = Markdown::RetrieveBareLinks.(fragment)
    return html if links.empty?

    titles = titles_for(links.map { |link| link["href"] })
    return html if titles.empty?

    links.each do |link|
      title = titles[link["href"]]
      link.content = title.truncate(LinkTitle::MAX_TITLE_LENGTH) if title.present?
    end
    # Without the default formatting, which adds a line break after a code
    # element at the end of a heading.
    fragment.to_html(save_with: Nokogiri::XML::Node::SaveOptions::AS_HTML)
  end

  private
  def titles_for(urls)
    exercism = Markdown::RetrieveExercismLinkTitles.(urls)
    others = urls.uniq.select { |url| LinkTitle.fetchable?(url) }
    return exercism if others.empty?

    LinkTitle.where(url: others).where.not(title: nil).pluck(:url, :title).to_h.merge(exercism)
  end

  memoize
  def fragment = Loofah.fragment(html)
end
