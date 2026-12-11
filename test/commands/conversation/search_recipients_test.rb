require "test_helper"

class Conversation::SearchRecipientsTest < ActiveSupport::TestCase
  test "admins find anyone by the start of their handle" do
    admin = create :user, :admin
    anna = create :user, handle: "anna"
    annabel = create :user, :maintainer, handle: "Annabel"
    create :user, handle: "hanna"

    assert_equal [anna, annabel], Conversation::SearchRecipients.(admin, "ann").to_a
    assert_equal [anna, annabel], Conversation::SearchRecipients.(admin, "@ANN").to_a
  end

  test "super-trusted people find only other super-trusted people" do
    maintainer = create :user, :maintainer
    create :user, handle: "sam-student"
    supermentor = create :user, :supermentor, handle: "sam-supermentor"
    moderator = create :user, roles: [:moderator], handle: "sam-moderator"
    admin = create :user, :admin, handle: "sam-admin"
    create :user, :staff, handle: "sam-staff"

    assert_equal [admin, moderator, supermentor], Conversation::SearchRecipients.(maintainer, "sam").to_a
  end

  test "other people find nobody" do
    create :user, :maintainer, handle: "sam"

    assert_empty Conversation::SearchRecipients.(create(:user), "sam")
  end

  test "leaves out the searcher, the system user and the ghost" do
    admin = create :user, :admin, handle: "exercism-admin"
    create :user, :system, handle: "exercism-bot"
    create :user, :ghost, handle: "exercism-ghost"

    assert_empty Conversation::SearchRecipients.(admin, "exercism")
  end

  test "a blank query finds nobody" do
    create :user

    assert_empty Conversation::SearchRecipients.(create(:user, :admin), " ")
  end

  test "uses the handle prefix index" do
    relation = Conversation::SearchRecipients.(create(:user, :admin), "ann")
    plan = User.transaction do
      # A table this small would otherwise get a sequential scan.
      User.connection.execute("SET LOCAL enable_seqscan = off")
      # On so few rows, the order by handle can pick the plain handle index.
      User.connection.select_values("EXPLAIN #{relation.unscope(:order, :limit).to_sql}").join("\n")
    end

    assert_includes plan, "index_users_on_lower_handle_pattern"
  end
end
