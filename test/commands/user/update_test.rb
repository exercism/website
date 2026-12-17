require "test_helper"

class User::UpdateTest < ActiveSupport::TestCase
  test "updates user and profile with hash" do
    user = create :user, name: "foobar"
    profile = create :user_profile, user:, twitter: "foobar123"

    User::Update.(
      user,
      user: { name: "iHiD1" },
      profile: { twitter: "iHiD2" }
    )

    assert_equal 'iHiD1', user.name
    assert_equal 'iHiD2', profile.twitter
  end

  test "updates user and profile with params" do
    user = create :user, name: "foobar"
    profile = create :user_profile, user:, twitter: "foobar123"

    User::Update.(
      user,
      ActionController::Parameters.new(user: { name: "iHiD1" }, profile: { twitter: "iHiD2" })
    )

    assert_equal 'iHiD1', user.name
    assert_equal 'iHiD2', profile.twitter
  end

  test "updates user with hash" do
    user = create :user, name: "foobar"
    User::Update.(user, user: { name: "iHiD1" })
    assert_equal 'iHiD1', user.name
  end

  test "updates user with params" do
    user = create :user, name: "foobar"
    User::Update.(user, ActionController::Parameters.new(user: { name: "iHiD1" }))
    assert_equal 'iHiD1', user.name
  end

  test "updates profile with hash" do
    user = create :user, name: "foobar"
    profile = create :user_profile, user:, twitter: "foobar123"
    User::Update.(user, profile: { twitter: "iHiD2" })
    assert_equal 'iHiD2', profile.twitter
  end

  test "updates profile with params" do
    user = create :user, name: "foobar"
    profile = create :user_profile, user:, twitter: "foobar123"
    User::Update.(user, ActionController::Parameters.new(profile: { twitter: "iHiD2" }))
    assert_equal 'iHiD2', profile.twitter
  end

  test "copes with nil params" do
    assert_nothing_raised do
      User::Update.(create(:user), ActionController::Parameters.new(user: nil, profile: nil))
    end
  end

  test "updates linkedin" do
    user = create :user
    profile = create(:user_profile, user:)

    User::Update.(user, profile: { linkedin: "linkedin.com/in/foo" })

    assert_equal "https://linkedin.com/in/foo", profile.reload.linkedin
  end

  test "aborts with errors for an invalid linkedin" do
    user = create :user
    profile = create(:user_profile, user:, linkedin: "https://linkedin.com/in/foo")

    result = User::Update.(user, profile: { linkedin: "ftp://linkedin.com/in/bar" })

    refute result.succeeded?
    assert_equal [[{ linkedin: ["is invalid"] }]], result.errors
    assert_equal "https://linkedin.com/in/foo", profile.reload.linkedin
  end

  test "updates vimrc" do
    user = create :user
    User::Update.(user, ActionController::Parameters.new(user: { vimrc: "map <Space> <C-F>" }))
    assert_equal "map <Space> <C-F>", user.reload.vimrc
  end

  test "rejects a vimrc that is too long" do
    user = create :user

    errors = nil
    User::Update.(user, user: { vimrc: "a" * 10_001 }).on_failure { |ers| errors = ers }

    refute_nil errors
    assert_nil user.reload.vimrc
  end
end
