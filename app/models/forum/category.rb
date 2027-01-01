class Forum::Category
  AUDIENCES = %i[everyone bootcamp moderators maintainer_admins].freeze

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

  def self.all = ALL

  def self.top_level = all.reject(&:parent)
  def self.keys = all.map(&:key)
  def self.find_by(key:) = all.find { |category| category.key == key.to_s }
  def self.find(key) = find_by(key:) || raise(ActiveRecord::RecordNotFound, "No forum category #{key}")

  def self.from_path(path)
    parent_slug, slug = path.to_s.split("/", 2)
    parent = top_level.find { |category| category.slug == parent_slug }
    return parent if slug.nil?

    parent&.subcategories&.find { |category| category.slug?(slug) }
  end

  # Check each parent before its subcategories, which relies on ALL listing every parent first.
  def self.visible_to(user)
    audiences = Forum.audiences(user)
    all.each_with_object([]) do |category, visible|
      next unless audiences.include?(category.audience)
      next if category.parent && visible.exclude?(category.parent)

      visible << category
    end
  end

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

  def name = I18n.t(key, scope: "forum.categories.names")
  def description = I18n.t(key, scope: "forum.categories.descriptions")
  def to_param = key

  def live_stream = ["forum_category", key]

  def moderators_only_threads? = @moderators_only_threads || !!parent&.moderators_only_threads?
  def track_specific? = @track_specific.nil? ? !!parent&.track_specific? : @track_specific
  def locale_specific? = @locale_specific || !!parent&.locale_specific?

  def slug?(word) = word == slug || old_slugs.include?(word)

  def accepts_threads_from?(user) = !moderators_only_threads? || Forum.moderator?(user)
  def visible_to?(user) = self.class.visible_to(user).include?(self)

  def path_slug = parent ? "#{parent.slug}/#{slug}" : slug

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
