require "test_helper"

class Forum::CategoryTest < ActiveSupport::TestCase
  test "every key, and every slug within its parent, is unique" do
    assert_equal Forum::Category.keys.uniq, Forum::Category.keys
    assert_equal Forum::Category.top_level.map(&:slug).uniq, Forum::Category.top_level.map(&:slug)
    Forum::Category.top_level.each do |category|
      assert_equal category.subcategories.map(&:slug).uniq, category.subcategories.map(&:slug)
    end
  end

  test "slugs are lowercase words joined by hyphens" do
    Forum::Category.all.map(&:slug).each { |slug| assert_match(/\A[a-z0-9-]+\z/, slug) }
  end

  test "path_slug includes the parent" do
    assert_equal "support", Forum::Category.find(:support).path_slug
    assert_equal "support/translation", Forum::Category.find(:support_translation).path_slug
  end

  test "from_path finds top-level and subcategories" do
    assert_equal Forum::Category.find(:programming), Forum::Category.from_path("programming")
    assert_equal Forum::Category.find(:support_translation), Forum::Category.from_path("support/translation")
    assert_nil Forum::Category.from_path("programming/translation")
    assert_nil Forum::Category.from_path("nope")
  end

  test "find raises for an unknown key and find_by gives nil" do
    assert_raises(ActiveRecord::RecordNotFound) { Forum::Category.find(:nope) }
    assert_nil Forum::Category.find_by(key: "nope")
    assert_equal "programming", Forum::Category.find("programming").key
  end

  test "subcategories take their parent's flags" do
    moderators = Forum::Category.find(:building_moderators)

    assert moderators.track_specific?
    assert_equal Forum::Category.find(:building), moderators.parent
    refute Forum::Category.find(:off_topic).track_specific?
    assert Forum::Category.find(:announcements).moderators_only_threads?
  end

  test "a subcategory can turn off its parent's track filter" do
    building = Forum::Category.find(:building)

    assert building.track_specific?
    assert_equal %w[building_maintainer_admins building_moderators building_representations building_snippets],
      building.subcategories.select(&:track_specific?).map(&:key).sort
    refute Forum::Category.find(:building_forum).track_specific?
  end

  test "in Bugs, problems and questions, only Exercises & Content is about tracks, and only Translation about languages" do
    support = Forum::Category.find(:support)

    assert_equal %w[support_content], support.subcategories.select(&:track_specific?).map(&:key)
    assert_equal %w[support_translation], support.subcategories.select(&:locale_specific?).map(&:key)
    refute support.track_specific?
    refute support.locale_specific?
  end

  test "an area's old slug still finds it" do
    content = Forum::Category.find(:support_content)

    assert_equal "Exercises & Content", content.name
    assert_equal content, Forum::Category.from_path("support/exercises-and-content")
    assert_equal content, Forum::Category.from_path("support/content")
  end

  test "a signed-out visitor and a plain user see the categories for everyone" do
    expected = Forum::Category.all.select { |category| category.audience == :everyone }

    assert_equal expected, Forum::Category.visible_to(nil)
    assert_equal expected, Forum::Category.visible_to(create(:user))
    refute_includes expected.map(&:key), "bootcamp"
    refute_includes expected.map(&:key), "building_moderators"
    refute_includes expected.map(&:key), "building_maintainer_admins"
  end

  test "bootcamp attendees and mentors see Bootcamp" do
    attendee = create :user
    attendee.data.update!(bootcamp_attendee: true)
    mentor = create :user
    mentor.data.update!(bootcamp_mentor: true)

    [attendee, mentor].each do |user|
      assert Forum::Category.find(:bootcamp).visible_to?(user)
      refute Forum::Category.find(:building_moderators).visible_to?(user)
    end
  end

  test "moderators see Bootcamp and Moderators, and not Maintainer admins" do
    moderator = create :user, roles: [:moderator]

    assert Forum::Category.find(:bootcamp).visible_to?(moderator)
    assert Forum::Category.find(:building_moderators).visible_to?(moderator)
    refute Forum::Category.find(:building_maintainer_admins).visible_to?(moderator)
  end

  test "maintainer admins see Maintainer admins, and plain maintainers don't" do
    maintainer_admin = create :user, roles: [:maintainer_admin]
    maintainer = create :user, roles: [:maintainer]

    assert Forum::Category.find(:building_maintainer_admins).visible_to?(maintainer_admin)
    refute Forum::Category.find(:building_moderators).visible_to?(maintainer_admin)
    refute Forum::Category.find(:building_maintainer_admins).visible_to?(maintainer)
  end

  test "admins see every category" do
    assert_equal Forum::Category.all, Forum::Category.visible_to(create(:user, roles: [:admin]))
  end

  test "visible_to works out the user's audiences once" do
    user = create :user
    Forum::DetermineAudiences.expects(:call).with(user).once.returns(%i[everyone moderators])

    visible = Forum::Category.visible_to(user).map(&:key)

    assert_includes visible, "building_moderators"
    refute_includes visible, "building_maintainer_admins"
    refute_includes visible, "bootcamp"
  end

  test "threads_count counts the category's own threads" do
    create :forum_thread, category: Forum::Category.find(:support)
    create :forum_thread, category: Forum::Category.find(:support_translation)

    assert_equal 1, Forum::Category.find(:support).threads_count
    assert_equal 1, Forum::Category.find(:support_translation).threads_count
    assert_equal 0, Forum::Category.find(:off_topic).threads_count
  end
end
