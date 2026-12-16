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

  test "deletes the user's concept authorships and contributorships" do
    create :user, :ghost
    user = create :user
    authorship = create(:concept_authorship, author: user)
    contributorship = create(:concept_contributorship, contributor: user)

    User::DestroyAccount.(user)

    refute User.exists?(user.id)
    refute Concept::Authorship.exists?(authorship.id)
    refute Concept::Contributorship.exists?(contributorship.id)
  end

  test "moves the content the user wrote to the ghost user" do
    ghost = create :user, :ghost
    user = create :user
    representation = create :exercise_representation, feedback_author: user, feedback_editor: user
    video = create :community_video, submitted_by: user, author: user
    blog_post = create :blog_post, author: user
    story = create :community_story, interviewer: user, interviewee: user
    site_update = create :arbitrary_site_update, author: user, track: representation.track
    submission_representation = create :submission_representation, mentor_id: user.id

    User::DestroyAccount.(user)

    refute User.exists?(user.id)
    assert_equal ghost.id, representation.reload.feedback_author_id
    assert_equal ghost.id, representation.feedback_editor_id
    assert_equal ghost.id, video.reload.submitted_by_id
    assert_nil video.author_id
    assert_equal ghost.id, blog_post.reload.author_id
    assert_equal ghost.id, story.reload.interviewer_id
    assert_equal ghost.id, story.interviewee_id
    assert_equal ghost.id, site_update.reload.author_id
    assert_nil submission_representation.reload.mentor_id
  end

  test "takes the user out of their conversations, and keeps them for everyone else" do
    create :user, :ghost
    user = create :user
    other = create :user
    conversation = create :conversation, users: [user, other]
    create :conversation_message, conversation:, user: other
    create :conversation_message, conversation:, user: user

    User::DestroyAccount.(user)

    assert_equal [other], conversation.reload.users
    assert_equal [other.id], Conversation::Message.pluck(:user_id)
  end

  # Each of these columns has a foreign key to users, so a row left behind
  # will stop the account from being deleted. When a new foreign key to users
  # is added, make User::DestroyAccount remove or reassign its rows, then add it here.
  test "every foreign key to users is handled" do
    handled = %w[
      blog_posts.author_id
      community_stories.interviewee_id
      community_stories.interviewer_id
      community_videos.author_id
      community_videos.submitted_by_id
      conversation_messages.user_id
      conversation_participants.user_id
      donations_payments.user_id
      donations_subscriptions.user_id
      exercise_approach_authorships.user_id
      exercise_approach_contributorships.user_id
      exercise_approach_introduction_authorships.user_id
      exercise_approach_introduction_contributorships.user_id
      exercise_article_authorships.user_id
      exercise_article_contributorships.user_id
      exercise_authorships.user_id
      exercise_contributorships.user_id
      exercise_representations.feedback_author_id
      exercise_representations.feedback_editor_id
      forum_category_watches.user_id
      forum_drafts.user_id
      forum_likes.user_id
      forum_post_revisions.user_id
      forum_posts.user_id
      forum_thread_readings.user_id
      forum_thread_watches.user_id
      forum_threads.last_post_user_id
      forum_threads.resolution_marked_by_id
      forum_threads.user_id
      github_team_members.user_id
      mentor_discussion_posts.user_id
      mentor_discussions.mentor_id
      mentor_student_relationships.mentor_id
      mentor_student_relationships.student_id
      mentor_testimonials.mentor_id
      mentor_testimonials.student_id
      moderation_actions.actor_id
      moderation_actions.user_id
      moderation_checks.user_id
      moderation_items.reporter_id
      moderation_items.resolved_by_id
      moderation_items.user_id
      problem_reports.user_id
      scratchpad_pages.user_id
      site_updates.author_id
      solution_assistant_conversations.user_id
      solutions.user_id
      submission_representations.mentor_id
      submission_representations.mentored_by_id
      task_people.user_id
      task_watches.user_id
      track_concept_authorships.user_id
      track_concept_contributorships.user_id
      uploaded_images.user_id
      user_acquired_badges.user_id
      user_activities.user_id
      user_auth_tokens.user_id
      user_bootcamp_data.user_id
      user_communication_preferences.user_id
      user_dismissed_introducers.user_id
      user_github_solution_syncers.user_id
      user_notifications.user_id
      user_preferences.user_id
      user_profiles.user_id
      user_reputation_periods.user_id
      user_reputation_tokens.user_id
      user_track_mentorships.user_id
      user_track_viewed_community_solutions.user_id
      user_track_viewed_exercise_approaches.user_id
      user_tracks.user_id
    ]

    connection = ActiveRecord::Base.connection
    foreign_keys = connection.tables.flat_map do |table|
      connection.foreign_keys(table).
        select { |fk| fk.to_table == "users" }.
        map { |fk| "#{table}.#{fk.column}" }
    end

    assert_empty foreign_keys - handled
  end

  test "leaves the user's tasks" do
    user = create :user
    task = create :task
    Task::UpdatePeople.(task, waiting_on: [user], contributors: [user])

    User::DestroyAccount.(user)

    assert_empty TaskPerson.all
    assert_empty TaskWatch.all
    assert Task.exists?(task.id)
  end
end
