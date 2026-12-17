# The forum's categories. They are fixed and defined here in code, so changing
# one needs a deploy. Their names and descriptions are in
# config/locales/forum/categories.yml, so they are translated. Each has a key
# that never changes, and threads, drafts and category watches store that key
# in their category column (see Forum::Category::Type). A category's slug is in
# its list's URL, so changing a slug breaks links to its lists. In JSON and in
# the API's category_id params, a category's id is its key.
#
# A top-level category can have subcategories (areas), as Bugs, problems and
# questions does. A subcategory has its own key, and has its own flags as well
# as its parent's. A subcategory can set track_specific: false to turn off its
# parent's track filter.
class Forum::Category
  # An audience limits a category to one group of users, and the category is
  # a 404 for everyone else. Forum.audiences says which groups a user belongs
  # to. To add a group, add an audience here and say who belongs to it there.
  AUDIENCES = %i[everyone bootcamp moderators maintainer_admins].freeze

  # The categories in the order the forum lists them. The flags are:
  # - moderators_only_threads: only moderators start threads, and anyone can
  #   reply, as in Announcements.
  # - track_specific: threads can be about a track, so the list has a track
  #   filter and each track has its own list.
  # - locale_specific: threads can be about one of the languages Exercism is
  #   served in (Forum::THREAD_LOCALES), so the list has a language filter and
  #   each language has its own list.
  # - old_slugs: slugs the category had before, whose URLs redirect to its
  #   current one.
  # - audience: one of AUDIENCES, or :everyone if it is left out. A
  #   subcategory is visible to the people in its own audience who can also
  #   see its parent.
  DEFINITIONS = [
    { key: "announcements", slug: "announcements-and-behind-the-scenes", moderators_only_threads: true },
    { key: "programming", slug: "programming", track_specific: true },
    {
      key: "support", slug: "support",
      subcategories: [
        { key: "support_questions", slug: "questions" },
        { key: "support_translation", slug: "translation", locale_specific: true },
        { key: "support_accessibility", slug: "accessibility" },
        { key: "support_content", slug: "exercises-and-content", old_slugs: %w[content], track_specific: true },
        { key: "support_account", slug: "account" },
        { key: "support_other", slug: "other" }
      ]
    },
    {
      key: "building", slug: "building-exercism", track_specific: true,
      subcategories: [
        { key: "building_forum", slug: "forum", track_specific: false },
        { key: "building_snippets", slug: "snippets" },
        { key: "building_representations", slug: "representations" },
        { key: "building_maintainer_admins", slug: "maintainer-admins", audience: :maintainer_admins },
        { key: "building_moderators", slug: "moderators", audience: :moderators }
      ]
    },
    { key: "off_topic", slug: "off-topic" },
    { key: "bootcamp", slug: "bootcamp", audience: :bootcamp }
  ].freeze

  THREADS_COUNTS_CACHE_KEY = "forum:category-threads-counts".freeze

  # Every category, with each top-level one followed by its subcategories.
  # Every other lookup goes through this.
  def self.all = ALL

  def self.top_level = all.reject(&:parent)
  def self.keys = all.map(&:key)
  def self.find_by(key:) = all.find { |category| category.key == key.to_s }
  def self.find(key) = find_by(key:) || raise(ActiveRecord::RecordNotFound, "No forum category #{key}")

  # Finds a category from "slug" or "parent/slug". An old slug finds it too.
  def self.from_path(path)
    parent_slug, slug = path.to_s.split("/", 2)
    parent = top_level.find { |category| category.slug == parent_slug }
    return parent if slug.nil?

    parent&.subcategories&.find { |category| category.slug?(slug) }
  end

  # A subcategory is visible to the people in its own audience who can also
  # see its parent, and the parent comes first in ALL.
  def self.visible_to(user)
    audiences = Forum.audiences(user)
    all.each_with_object([]) do |category, visible|
      next unless audiences.include?(category.audience)
      next if category.parent && visible.exclude?(category.parent)

      visible << category
    end
  end

  # The number of threads in each category, keyed by the category's key. A
  # thread that waits for moderation is in no count, for anyone
  # (see Forum::Thread.listed), so a category's count is the same for everyone
  # who can see it, and one copy is cached for a minute.
  def self.threads_counts
    Rails.cache.fetch(THREADS_COUNTS_CACHE_KEY, expires_in: 1.minute) do
      Forum::Thread.listed.group(:category).count.to_h { |category, count| [category&.key, count] }.compact
    end
  end

  attr_reader :key, :slug, :old_slugs, :parent, :subcategories, :audience

  def initialize(key:, slug:, parent: nil, subcategories: [], old_slugs: [],
                 moderators_only_threads: false, track_specific: nil, locale_specific: false, audience: :everyone)
    raise ArgumentError, "Unknown audience #{audience}" unless AUDIENCES.include?(audience)

    @key = key
    @slug = slug
    @old_slugs = old_slugs.freeze
    @parent = parent
    @moderators_only_threads = moderators_only_threads
    @track_specific = track_specific
    @locale_specific = locale_specific
    @audience = audience
    @subcategories = subcategories.map { |sub| self.class.new(**sub, parent: self) }.freeze
    freeze
  end

  def id = key

  # The name and description are in the reader's locale, from
  # config/locales/forum/categories.yml.
  def name = I18n.t(key, scope: "forum.categories.names")
  def description = I18n.t(key, scope: "forum.categories.descriptions")
  def to_param = key

  # What the lists with this category's threads listen to (see
  # Forum::Thread::NotifyReaders).
  def live_stream = ["forum_category", key]

  # A subcategory has these if its parent does, except that it can set
  # track_specific itself.
  def moderators_only_threads? = @moderators_only_threads || !!parent&.moderators_only_threads?
  def track_specific? = @track_specific.nil? ? !!parent&.track_specific? : @track_specific
  def locale_specific? = @locale_specific || !!parent&.locale_specific?

  def slug?(word) = word == slug || old_slugs.include?(word)

  # Anyone can reply in a category, but only moderators can start threads in
  # one that is moderators-only, such as Announcements.
  def accepts_threads_from?(user) = !moderators_only_threads? || Forum.moderator?(user)
  def visible_to?(user) = self.class.visible_to(user).include?(self)

  # The path of the category's list below /forum, such as "programming" or
  # "support/translation" (see Forum.list_path_segments).
  def path_slug = parent ? "#{parent.slug}/#{slug}" : slug

  # Only the category's own threads count, so a parent's count never includes
  # an area that the viewer can't see. The lists' counts, which include the
  # areas the viewer can see, come from Forum::Thread::CountUnseenByCategory.
  def threads_count = self.class.threads_counts.fetch(key, 0)

  def ==(other) = other.is_a?(Forum::Category) && other.key == key
  alias eql? ==
  delegate :hash, to: :key
  def inspect = "#<Forum::Category #{key}>"

  ALL = DEFINITIONS.flat_map do |definition|
    category = new(**definition)
    [category, *category.subcategories]
  end.freeze
  private_constant :ALL
end
