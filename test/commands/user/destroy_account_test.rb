require "test_helper"

class User::DestroyAccountTest < ActiveSupport::TestCase
  test "resets then destroys" do
    user = create :user

    # Create all the things the person might have
    rel_1 = create :mentor_student_relationship, mentor: user
    rel_2 = create :mentor_student_relationship, student: user
    rel_3 = create :mentor_student_relationship
    subscription = create(:payments_subscription, user:)
    payment_1 = create(:payments_payment, user:, subscription:)
    payment_2 = create(:payments_payment, user:)

    User::ResetAccount.expects(:call).with(user)

    User::DestroyAccount.(user)

    assert_raises ActiveRecord::RecordNotFound, &proc { user.reload }
    assert_raises ActiveRecord::RecordNotFound, &proc { rel_1.reload }
    assert_raises ActiveRecord::RecordNotFound, &proc { rel_2.reload }
    assert_raises ActiveRecord::RecordNotFound, &proc { subscription.reload }
    assert_raises ActiveRecord::RecordNotFound, &proc { payment_1.reload }
    assert_raises ActiveRecord::RecordNotFound, &proc { payment_2.reload }
    assert_nothing_raised { rel_3.reload }
  end

  test "moves a moderator's actions to the ghost user" do
    ghost = create :user, :ghost
    moderator = create :user
    action = ModerationAction.create!(actor: moderator, user: create(:user), action: "approved")

    User::DestroyAccount.(moderator)

    assert_equal ghost.id, action.reload.actor_id
  end

  test "test works without user track" do
    create :user, :ghost

    user = create :user
    solution = create(:practice_solution, user:)
    submission = create(:submission, solution:)
    iteration = create(:iteration, solution:, submission:)
    solution.update!(published_iteration: iteration)

    User::DestroyAccount.(user)
  end

  test "deletes the moderation records about the user and keeps the reports they made" do
    create :user, :system
    user = create :user, roles: []
    Moderation::FlagUser.(user, jev_flagged)
    reporter = create :user, roles: [:staff]
    item = Moderation::CreateReviewItem.(create(:solution_comment), create(:user), report_cause(reporter:))

    User::DestroyAccount.(user)
    User::DestroyAccount.(reporter)

    refute User.exists?(user.id)
    assert_equal 0, ModerationItem.where(user_id: user.id).count
    assert_nil item.reload.reporter_id
  end

  test "deletes the user's conversations for everyone in them" do
    create :user, :ghost
    user = create :user
    other = create :user
    conversation = create :conversation, users: [user, other]
    create :conversation_message, conversation:, user: other
    create :conversation_message, conversation:, user: user

    User::DestroyAccount.(user)

    refute Conversation.exists?(conversation.id)
    assert_equal 0, Conversation::Message.count
    assert other.reload
  end
end
