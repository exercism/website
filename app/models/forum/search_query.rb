# What a search asks for: the words to look for, and the filters that came
# from the search box (see Forum::Thread::ParseSearchQuery). Handles, category
# paths and slugs are kept as typed. Forum::Thread::Search looks them up.
class Forum::SearchQuery
  ATTRIBUTES = %i[
    terms users started_by categories tracks exercises locales statuses scopes personal pinned images
    min_posts max_posts min_views max_views after before order
  ].freeze

  attr_accessor(*ATTRIBUTES)

  def initialize(**attributes)
    @terms = ""
    @users = []
    @started_by = []
    @categories = []
    @tracks = []
    @exercises = []
    @locales = []
    @statuses = []
    @scopes = []
    @personal = []
    @pinned = false
    @images = false
    attributes.each { |name, value| public_send("#{name}=", value) }
  end

  # Nothing to look for, so a search finds nothing.
  def empty? = terms.blank? && !filters?

  def filters?
    ATTRIBUTES.excluding(:terms).any? { |name| public_send(name).present? }
  end

  # Whether the search is about who wrote posts or what they have, as in
  # "@alice", "with:images", "in:replies" and "in:likes". A title can't meet
  # these, so the search looks at posts and not titles.
  def about_posts?
    users.any? || images || scopes.include?(:replies) || (personal & %i[likes posted]).any?
  end

  # Whether posts must be looked at even when there are no words. "in:first"
  # counts, because the title belongs to the opening post.
  def post_filters? = about_posts? || scopes.include?(:first)
end
