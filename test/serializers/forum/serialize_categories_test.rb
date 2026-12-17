require "test_helper"

class Forum::SerializeCategoriesTest < ActiveSupport::TestCase
  test "nests subcategories under their parents, in order" do
    create :forum_thread, category: Forum::Category.find(:support_translation)

    result = Forum::SerializeCategories.(Forum::Category.all)

    assert_equal(%w[announcements-and-behind-the-scenes programming support building-exercism off-topic bootcamp],
      result.map { |c| c[:slug] })
    support = result.find { |c| c[:id] == "support" }
    assert_equal(%w[questions translation accessibility exercises-and-content account other], support[:subcategories].pluck(:slug))
    assert_equal({
      id: "support_translation", slug: "translation", path: "support/translation", name: "Translation",
      description: "Translating Exercism, and problems with translations.",
      parent_id: "support", threads_count: 1, audience: :everyone,
      is_moderators_only_threads: false, is_track_specific: false, is_locale_specific: true,
      locales: Forum::RetrieveThreadLocales.()
    }, support[:subcategories].find { |c| c[:id] == "support_translation" })
    assert_includes support[:subcategories].find { |c| c[:id] == "support_translation" }[:locales],
      { code: "pt-BR", name: "português do Brasil (Brazilian Portuguese)" }
    refute support[:subcategories].find { |c| c[:id] == "support_questions" }.key?(:locales)
    assert_equal "Something on Exercism is broken, or you have a question about using it.", support[:description]
    assert_empty result.last[:subcategories]
    assert_equal :bootcamp, result.last[:audience]
  end

  test "says which categories have a track filter" do
    building = Forum::SerializeCategories.([Forum::Category.find(:building), Forum::Category.find(:building_forum),
                                            Forum::Category.find(:building_moderators)]).first

    assert building[:is_track_specific]
    assert_equal [false, true], building[:subcategories].pluck(:is_track_specific)
  end

  test "leaves out the subcategories that aren't given" do
    result = Forum::SerializeCategories.([Forum::Category.find(:building), Forum::Category.find(:building_moderators)])

    assert_equal(["building_moderators"], result.first[:subcategories].map { |c| c[:id] })
  end

  test "reads the threads counts from the cache once for all the categories" do
    reads = 0
    subscriber = ActiveSupport::Notifications.subscribe("cache_read.active_support") do |event|
      reads += 1 if event.payload[:key] == Forum::Category::RetrieveThreadsCounts::CACHE_KEY
    end

    Forum::SerializeCategories.(Forum::Category.all)

    assert_equal 1, reads
  ensure
    ActiveSupport::Notifications.unsubscribe(subscriber)
  end
end
