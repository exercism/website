# Makes the forum's fixed set of categories. It can run again: a category that
# exists keeps its id and is brought up to date, so the threads in it stay.
class Forum::Category::CreateDefaults
  include Mandate

  def call
    CATEGORIES.each_with_index do |attributes, position|
      subcategories = attributes[:subcategories] || []
      category = upsert(nil, attributes.except(:subcategories), position)
      subcategories.each_with_index { |sub, index| upsert(category, sub, index) }
    end
  end

  private
  def upsert(parent, attributes, position)
    Forum::Category.find_or_initialize_by(parent:, slug: attributes.fetch(:name).parameterize).tap do |category|
      category.update!(**FLAGS, **attributes, position:)
    end
  end

  FLAGS = { moderators_only_threads: false, track_specific: false, audience: :everyone }.freeze

  CATEGORIES = [
    {
      name: "Announcements and behind the scenes",
      description: "News and updates from the Exercism team.",
      moderators_only_threads: true
    },
    {
      name: "Using Exercism",
      description: "Stuck on an exercise, discussing a solution, learning a language.",
      track_specific: true
    },
    {
      name: "Bugs and problems",
      description: "Something on Exercism is broken.",
      track_specific: true
    },
    {
      name: "Building Exercism",
      description: "Tracks, exercises, tooling, translation and the website.",
      track_specific: true,
      subcategories: [
        { name: "Translation", description: "Translating Exercism into other languages." },
        { name: "Tooling", description: "Test runners, analyzers, representers and the other tools behind the tracks." },
        { name: "Problem specifications", description: "The shared descriptions and test data that tracks build exercises from." },
        { name: "Website", description: "The code and design of the Exercism website." }
      ]
    },
    {
      name: "Off-topic",
      description: "Everything else."
    },
    {
      name: "Bootcamp",
      description: "For the people who took part in the Exercism Bootcamp.",
      audience: :bootcamp
    }
  ].freeze
  private_constant :CATEGORIES, :FLAGS
end
