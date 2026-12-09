# The forum's categories. They are fixed and defined here in code, so changing
# one needs a deploy. Each has a key that never changes, and threads, drafts
# and category watches store that key in their category column (see
# Forum::Category::Type). A category's slug is in its list's URL, so when a
# slug changes, add the old one to Forum::FORMER_CATEGORY_SLUGS. In JSON and
# in the API's category_id params, a category's id is its key.
#
# A top-level category can have subcategories (areas), as Bugs, problems and
# questions does. A subcategory has its own key and takes its parent's flags.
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
  # - audience: one of AUDIENCES, or :everyone if it is left out. A
  #   subcategory is visible to the people in its own audience who can also
  #   see its parent.
  DEFINITIONS = [
    {
      key: "announcements", slug: "announcements-and-behind-the-scenes",
      name: "Announcements and behind the scenes",
      description: "News and updates from the Exercism team.",
      moderators_only_threads: true
    },
    {
      key: "programming", slug: "programming",
      name: "Programming",
      description: "Stuck on an exercise, discussing a solution, learning a language.",
      track_specific: true
    },
    {
      key: "support", slug: "support",
      name: "Bugs, problems and questions",
      description: "Something on Exercism is broken, or you have a question about using it.",
      track_specific: true,
      subcategories: [
        { key: "support_questions", slug: "questions", name: "Questions",
          description: "How to use Exercism, such as whether there is a dark mode." },
        { key: "support_translation", slug: "translation", name: "Translation",
          description: "Translating Exercism, and problems with translations." },
        { key: "support_accessibility", slug: "accessibility", name: "Accessibility",
          description: "Something is hard to see, read or use." },
        { key: "support_content", slug: "content", name: "Content",
          description: "Mistakes in exercises, concepts and docs." },
        { key: "support_account", slug: "account", name: "Account",
          description: "Logging in, settings and your profile." },
        { key: "support_other", slug: "other", name: "Other",
          description: "Any other problem." }
      ]
    },
    {
      key: "building", slug: "building-exercism",
      name: "Building Exercism",
      description: "Tracks, exercises, tooling, translation and the website.",
      track_specific: true,
      subcategories: [
        { key: "building_maintainer_admins", slug: "maintainer-admins", name: "Maintainer admins",
          description: "For Exercism's maintainer admins.", audience: :maintainer_admins },
        { key: "building_moderators", slug: "moderators", name: "Moderators",
          description: "For Exercism's moderators.", audience: :moderators }
      ]
    },
    {
      key: "off_topic", slug: "off-topic",
      name: "Off-topic",
      description: "Everything else."
    },
    {
      key: "bootcamp", slug: "bootcamp",
      name: "Bootcamp",
      description: "For the people who took part in the Exercism Bootcamp.",
      audience: :bootcamp
    }
  ].freeze

  THREADS_COUNTS_CACHE_KEY = "forum:category-threads-counts".freeze

  # Every category, with each top-level one followed by its subcategories.
  # Every other lookup goes through this.
  def self.all = ALL

  def self.top_level = all.reject(&:parent)
  def self.keys = all.map(&:key)
  def self.find_by(key:) = all.find { |category| category.key == key.to_s }
  def self.find(key) = find_by(key:) || raise(ActiveRecord::RecordNotFound, "No forum category #{key}")

  # Finds a category from "slug" or "parent/slug".
  def self.from_path(path)
    parent_slug, slug = path.to_s.split("/", 2)
    parent = top_level.find { |category| category.slug == parent_slug }
    return parent if slug.nil?

    parent&.subcategories&.find { |category| category.slug == slug }
  end

  def self.visible_to(user) = all.select { |category| category.visible_to?(user) }

  # The number of threads in each category, keyed by the category's key. A
  # deleted thread, or one that waits for moderation, is in no count, for anyone
  # (see Forum::Thread.listed), so a category's count is the same for everyone
  # who can see it, and one copy is cached for a minute.
  def self.threads_counts
    Rails.cache.fetch(THREADS_COUNTS_CACHE_KEY, expires_in: 1.minute) do
      Forum::Thread.listed.group(:category).count.to_h { |category, count| [category&.key, count] }.compact
    end
  end

  attr_reader :key, :slug, :name, :description, :parent, :subcategories, :audience

  def initialize(key:, slug:, name:, description:, parent: nil, subcategories: [],
                 moderators_only_threads: false, track_specific: false, audience: :everyone)
    raise ArgumentError, "Unknown audience #{audience}" unless AUDIENCES.include?(audience)

    @key = key
    @slug = slug
    @name = name
    @description = description
    @parent = parent
    @moderators_only_threads = moderators_only_threads
    @track_specific = track_specific
    @audience = audience
    @subcategories = subcategories.map { |sub| self.class.new(**sub, parent: self) }.freeze
    freeze
  end

  def id = key
  def to_param = key

  # A subcategory takes these from its parent.
  def moderators_only_threads? = @moderators_only_threads || !!parent&.moderators_only_threads?
  def track_specific? = @track_specific || !!parent&.track_specific?

  # Anyone can reply in a category, but only moderators can start threads in
  # one that is moderators-only, such as Announcements.
  def accepts_threads_from?(user) = !moderators_only_threads? || Forum.moderator?(user)
  def visible_to?(user) = Forum.audiences(user).include?(audience) && (parent.nil? || parent.visible_to?(user))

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
