require "test_helper"

class Moderation::UsersControllerTest < ActionDispatch::IntegrationTest
  test "redirects if not signed in" do
    get moderation_users_path

    assert_response :redirect
  end

  test "redirects regular users, staff, maintainers and maintainer admins" do
    [create(:user), create(:user, :staff), create(:user, :maintainer), create(:user, :maintainer_admin)].each do |user|
      sign_in!(user)

      get moderation_users_path

      assert_redirected_to root_path
    end
  end

  test "renders the Inertia page with the admin sidebar for admins and moderators" do
    [create(:user, :admin), create(:user, roles: [:moderator])].each do |user|
      sign_in!(user)

      get moderation_users_path

      assert_response :success
      assert_inertia_component "Moderation/Users/Index"
      assert_select "link[rel=stylesheet][href*=admin]"
      selected = inertia.props[:adminNav][:groups].flat_map { |group| group[:items] }.select { |item| item[:isSelected] }
      assert_equal ["Naughty Users"], selected.pluck(:title)
    end
  end

  test "lists disabled users with a link to enable each" do
    sign_in!(create(:user, roles: [:moderator]))
    create :user_profile, user: create(:user, handle: "disabled-one", name: "Disabled One", moderation_status: :disabled)
    create :user, handle: "approved-one", moderation_status: :approved
    create :user, handle: "purgatory-one", moderation_status: :purgatory
    create :user, handle: "active-one"

    get moderation_users_path

    assert_inertia_props(
      users: {
        results: [{
          handle: "disabled-one",
          name: "Disabled One",
          latestActionAt: nil,
          links: { profile: "/profiles/disabled-one", enable: "/api/v2/moderation/users/disabled-one/reverse" }
        }],
        meta: { currentPage: 1, totalCount: 1, totalPages: 1 }
      },
      sort: { column: nil, direction: nil },
      criteria: nil,
      links: { self: "/moderation/users", disable: "/api/v2/moderation/users" }
    )
  end

  test "sorts the disabled users" do
    sign_in!(create(:user, roles: [:moderator]))
    %w[beth alan carl].each { |handle| create :user, handle:, moderation_status: :disabled }

    get moderation_users_path(sort: "handle", dir: "desc")

    assert_equal %w[carl beth alan], inertia.props[:users][:results].pluck(:handle)
    assert_equal({ "column" => "handle", "direction" => "desc" }, inertia.props[:sort])
  end

  test "searches the disabled users" do
    sign_in!(create(:user, roles: [:moderator]))
    %w[beth alan bethany].each { |handle| create :user, handle:, name: "Someone", moderation_status: :disabled }

    get moderation_users_path(criteria: "beth", sort: "handle", dir: "desc")

    assert_equal %w[bethany beth], inertia.props[:users][:results].pluck(:handle)
    assert_equal "beth", inertia.props[:criteria]
  end

  test "shows the 20 most recent actions with their reasons" do
    moderator = create :user, roles: [:moderator], handle: "the-mod"
    sign_in!(moderator)
    user = create :user, handle: "target"
    21.times { ModerationAction.create!(actor: moderator, user:, action: "disabled") }
    latest = ModerationAction.create!(actor: moderator, user:, action: "purgatory", reason: "Spam links")

    get moderation_users_path

    actions = inertia.props[:recentActions]
    assert_equal 20, actions.size
    assert_equal(
      {
        id: latest.id,
        description: "Put in purgatory",
        actorHandle: "the-mod",
        userHandle: "target",
        reason: "Spam links",
        createdAt: latest.created_at.iso8601
      },
      actions.first.deep_symbolize_keys
    )
  end

  test "the old urls redirect to the new pages" do
    sign_in!(create(:user, roles: [:moderator]))

    get "/moderation/shadow_banned_users"
    assert_redirected_to "/moderation/users"
    get "/admin/disabled_users"
    assert_redirected_to "/moderation/users"
    get "/moderation"
    assert_redirected_to "/moderation/review/users"
    get "/moderation/review"
    assert_redirected_to "/moderation/review/users"
  end
end
