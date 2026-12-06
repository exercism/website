class Document::SearchDocs
  include Mandate

  DEFAULT_PAGE = 1
  DEFAULT_PER = 25

  def self.default_per
    DEFAULT_PER
  end

  def initialize(criteria: nil, track_slug: nil, page: nil, per: nil)
    @criteria = criteria
    @track_slug = track_slug
    @page = page.present? && page.to_i.positive? ? page.to_i : DEFAULT_PAGE
    @per = per.present? && per.to_i.positive? ? per.to_i : self.class.default_per
  end

  def call
    @docs = Document
    filter_criteria!
    filter_track!
    sort!

    @docs.page(page).per(per)
  end

  private
  attr_reader :criteria, :track_slug, :page, :per

  def filter_criteria!
    return if criteria.blank?

    criteria.strip.split(" ").each do |crit|
      @docs = @docs.where("title ILIKE ? OR blurb ILIKE ?", "%#{crit}%", "%#{crit}%")
    end
  end

  def filter_track!
    return if track_slug.blank?

    @docs = @docs.joins(:track).where('tracks.slug': track_slug)
  end

  def sort!
    @docs = @docs.order(id: :asc)
  end
end
