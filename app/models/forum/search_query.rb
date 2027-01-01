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

  def empty? = terms.blank? && !filters?

  def filters?
    ATTRIBUTES.excluding(:terms).any? { |name| public_send(name).present? }
  end

  def about_posts?
    users.any? || images || scopes.include?(:replies) || (personal & %i[likes posted]).any?
  end

  # Count in:first as a post filter, because a thread's title belongs to its opening post.
  def post_filters? = about_posts? || scopes.include?(:first)
end
