require "test_helper"

class Forum::CategoryTest < ActiveSupport::TestCase
  test "path_slug includes the parent" do
    parent = create :forum_category, slug: "programming"
    child = create :forum_category, slug: "ruby", parent: parent

    assert_equal "programming", parent.path_slug
    assert_equal "programming/ruby", child.path_slug
  end

  test "from_path finds top-level and subcategories" do
    parent = create :forum_category, slug: "programming"
    child = create :forum_category, slug: "ruby", parent: parent
    create :forum_category, slug: "ruby"

    assert_equal parent, Forum::Category.from_path("programming")
    assert_equal child, Forum::Category.from_path("programming/ruby")
    assert_nil Forum::Category.from_path("programming/python")
    assert_nil Forum::Category.from_path("nope")
  end

  test "slugs are unique within a parent" do
    create :forum_category, slug: "general"
    parent = create :forum_category

    refute build(:forum_category, slug: "general").valid?
    assert build(:forum_category, slug: "general", parent:).valid?
  end

  test "subcategories cannot have subcategories" do
    child = create :forum_category, parent: create(:forum_category)

    refute build(:forum_category, parent: child).valid?
  end

  test "public_only leaves out staff-only categories and their subcategories" do
    public_category = create :forum_category
    staff = create :forum_category, :staff_only
    staff_child = create :forum_category, parent: staff

    assert_equal [public_category], Forum::Category.public_only.to_a
    assert staff_child.staff_only?
  end

  test "visible_to? shows staff-only categories to staff" do
    staff_category = create :forum_category, :staff_only

    refute staff_category.visible_to?(nil)
    refute staff_category.visible_to?(create(:user))
    assert staff_category.visible_to?(create(:user, roles: [:moderator]))
    assert create(:forum_category).visible_to?(nil)
  end

  test "visible_to leaves out staff-only categories for everyone but staff" do
    public_category = create :forum_category
    staff_category = create :forum_category, :staff_only

    assert_equal [public_category], Forum::Category.visible_to(nil)
    assert_equal [public_category], Forum::Category.visible_to(create(:user))
    assert_equal [public_category, staff_category], Forum::Category.visible_to(create(:user, roles: [:moderator]))
  end

  test "a bootcamp category and its subcategories are visible to bootcamp attendees, mentors and moderators" do
    public_category = create :forum_category
    bootcamp = create :forum_category, audience: :bootcamp
    bootcamp_area = create :forum_category, parent: bootcamp
    attendee = create :user
    attendee.data.update!(bootcamp_attendee: true)
    mentor = create :user
    mentor.data.update!(bootcamp_mentor: true)
    moderator = create :user, roles: [:moderator]

    [attendee, mentor, moderator].each do |user|
      assert bootcamp.visible_to?(user)
      assert bootcamp_area.visible_to?(user)
      assert_equal [public_category, bootcamp, bootcamp_area].sort_by(&:id), Forum::Category.visible_to(user).sort_by(&:id)
    end
    [nil, create(:user)].each do |user|
      refute bootcamp.visible_to?(user)
      refute bootcamp_area.visible_to?(user)
      assert_equal [public_category], Forum::Category.visible_to(user).to_a
    end
  end

  test "a bootcamp category is restricted and kept out of public_only" do
    public_category = create :forum_category
    bootcamp = create :forum_category, audience: :bootcamp
    bootcamp_area = create :forum_category, parent: bootcamp

    assert_equal [public_category], Forum::Category.public_only.to_a
    assert public_category.public?
    assert bootcamp.restricted?
    assert bootcamp_area.restricted?
  end

  test "a staff-only category stays hidden from bootcamp attendees" do
    staff = create :forum_category, :staff_only, audience: :bootcamp
    attendee = create :user
    attendee.data.update!(bootcamp_attendee: true)

    refute staff.visible_to?(attendee)
    assert_empty Forum::Category.visible_to(attendee)
  end
end
