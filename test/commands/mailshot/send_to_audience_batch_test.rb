require 'test_helper'

class Mailshot::SendToAudienceBatchTest < ActiveSupport::TestCase
  test "schedules the next batch after the last id it sent to" do
    users = Array.new(4) { create :user, :admin }
    mailshot = create :mailshot

    assert_enqueued_with(
      job: MandateJob, args: [
        "Mailshot::SendToAudienceBatch",
        mailshot,
        :admins,
        :foobar,
        3,
        users.third.id
      ]
    ) do
      Mailshot::SendToAudienceBatch.(mailshot, :admins, :foobar, 3, 0)
    end
  end

  test "a batch starts straight after after_id" do
    users = Array.new(5) { create :user, :admin }
    mailshot = create :mailshot

    sent = []
    User::Mailshot::Send.stubs(:call).with { |user, _| sent << user }

    Mailshot::SendToAudienceBatch.(mailshot, :admins, nil, 2, users.second.id)
    assert_equal [users.third, users.fourth], sent
  end

  test "batches page through users in id order" do
    users = Array.new(5) { create :user, :admin }
    mailshot = create :mailshot

    # An update can move a row to the end of the table in Postgres
    users.first.update!(name: "Updated")

    sent = []
    User::Mailshot::Send.stubs(:call).with { |user, _| sent << user }

    Mailshot::SendToAudienceBatch.(mailshot, :admins, nil, 2, 0)
    assert_equal users.first(2), sent

    perform_enqueued_jobs_until_empty
    assert_equal users, sent
  end

  test "every user in an audience gets the mailshot once across several batches" do
    users = Array.new(7) { create :user, :admin }
    create :user
    mailshot = create :mailshot

    sent = []
    User::Mailshot::Send.stubs(:call).with { |user, _| sent << user }

    Mailshot::SendToAudienceBatch.(mailshot, :admins, nil, 2, 0)
    perform_enqueued_jobs_until_empty

    assert_equal users, sent
  end

  test "pages audiences from other tables by that table's own id" do
    users = Array.new(5) { create :user, :donor }
    mailshot = create :mailshot

    # Give the user_data rows ids in the opposite order to their users,
    # so paging by users.id would send to the wrong users.
    users.each_with_index do |user, idx|
      User::Data.where(id: user.data.id).update_all(id: 1_000_000 - idx)
    end

    sent = []
    User::Mailshot::Send.stubs(:call).with { |user, _| sent << user }

    assert_enqueued_with(
      job: MandateJob,
      args: ["Mailshot::SendToAudienceBatch", mailshot, :donors, nil, 2, 1_000_000 - 3]
    ) do
      Mailshot::SendToAudienceBatch.(mailshot, :donors, nil, 2, 0)
    end
    assert_equal [users.fifth, users.fourth], sent

    perform_enqueued_jobs_until_empty
    assert_equal users.reverse, sent
  end

  { admins: nil, insiders: nil, recent: 30 }.each do |audience, slug|
    test "#{audience} batches also start user_data after after_id" do
      users = Array.new(3) { create :user, :admin, :insider, last_visited_on: 1.day.ago }
      users.each { |user| 2.times { create :iteration, user: } }
      mailshot = create :mailshot

      sent = []
      User::Mailshot::Send.stubs(:call).with { |user, _| sent << user }

      assert_queries_match(/"user_data"."user_id" > #{users.first.id}/, count: 1) do
        Mailshot::SendToAudienceBatch.(mailshot, audience, slug, 10, users.first.id)
      end
      assert_equal users.last(2), sent
    end
  end

  test "batches of audiences without user_data don't filter on user_data" do
    user = create :user, :donor
    mailshot = create :mailshot
    User::Mailshot::Send.stubs(:call)

    assert_no_queries_match(/"user_data"."user_id" >/) do
      Mailshot::SendToAudienceBatch.(mailshot, :reputation, 0, 10, user.id - 1)
      Mailshot::SendToAudienceBatch.(mailshot, :donors, nil, 10, user.data.id - 1)
    end
  end

  test "doesn't schedule if there weren't enough records" do
    Array.new(2) { create :user, :admin }
    mailshot = create :mailshot

    Mailshot::SendToAudienceBatch.(mailshot, :admins, :foobar, 3, 0)
    perform_enqueued_jobs_until_empty # This shouldn't loop forever!
  end

  test "schedules if there were any jobs returned" do
    create :user, :admin
    mailshot = create :mailshot

    assert_enqueued_with(job: MandateJob) do
      Mailshot::SendToAudienceBatch.(mailshot, :admins, :foobar, 3, 0)
    end
  end

  test "schedules audience_for_donors" do
    mailshot = create :mailshot

    good_user = create :user, :donor
    bad_user = create :user

    User::Mailshot::Send.expects(:call).with(good_user, mailshot)
    User::Mailshot::Send.expects(:call).with(bad_user, mailshot).never

    Mailshot::SendToAudienceBatch.(mailshot, :donors, nil, 10, 0)
  end

  test "schedules audience_for_insiders" do
    mailshot = create :mailshot

    good_user = create :user, :insider
    bad_user = create :user

    User::Mailshot::Send.expects(:call).with(good_user, mailshot)
    User::Mailshot::Send.expects(:call).with(bad_user, mailshot).never

    Mailshot::SendToAudienceBatch.(mailshot, :insiders, nil, 10, 0)
  end

  test "schedules audience_for_translators" do
    mailshot = create :mailshot

    good_user = create :user
    good_user.update!(translator_locales: ["nl"])

    bad_user = create :user

    User::Mailshot::Send.expects(:call).with(good_user, mailshot)
    User::Mailshot::Send.expects(:call).with(bad_user, mailshot).never

    Mailshot::SendToAudienceBatch.(mailshot, :translators, nil, 10, 0)
  end

  %i[absolute_beginner beginner junior mid senior].each do |seniority|
    audience = "#{seniority}s".to_sym

    test "schedules audience_for_#{audience}" do
      mailshot = create :mailshot

      good_user = create :user
      good_user.data.update!(seniority:)

      bad_user = create :user
      bad_user.data.update!(seniority: seniority == :senior ? :beginner : :senior)

      User::Mailshot::Send.expects(:call).with(good_user, mailshot)
      User::Mailshot::Send.expects(:call).with(bad_user, mailshot).never

      Mailshot::SendToAudienceBatch.(mailshot, audience, nil, 10, 0)
    end
  end

  test "schedules audience_for_challenge" do
    mailshot = create :mailshot

    good_user = create :user, :donor
    create :user_challenge, challenge_id: '12in23', user: good_user

    bad_user = create :user
    create :user_challenge, challenge_id: 'foobar', user: bad_user

    User::Mailshot::Send.expects(:call).with(good_user, mailshot)
    User::Mailshot::Send.expects(:call).with(bad_user, mailshot).never

    Mailshot::SendToAudienceBatch.(mailshot, :challenge, '12in23', 10, 0)
  end

  test "schedules audience_for_reputation" do
    mailshot = create :mailshot

    good_user_1 = create :user, reputation: 50
    good_user_2 = create :user, reputation: 51
    bad_user = create :user, reputation: 49

    User::Mailshot::Send.expects(:call).with(good_user_1, mailshot)
    User::Mailshot::Send.expects(:call).with(good_user_2, mailshot)
    User::Mailshot::Send.expects(:call).with(bad_user, mailshot).never

    Mailshot::SendToAudienceBatch.(mailshot, :reputation, 50, 10, 0)
  end

  test "schedules audience for recently active" do
    mailshot = create :mailshot

    user_20 = create :user, last_visited_on: 20.days.ago
    user_30 = create :user, last_visited_on: 30.days.ago
    user_40 = create :user, last_visited_on: 40.days.ago
    user_new = create :user
    [user_20, user_30, user_40].each do |user|
      2.times { create :iteration, user: }
    end

    User::Mailshot::Send.expects(:call).with(user_20, mailshot)
    User::Mailshot::Send.expects(:call).with(user_30, mailshot)
    User::Mailshot::Send.expects(:call).with(user_40, mailshot).never
    User::Mailshot::Send.expects(:call).with(user_new, mailshot).never

    Mailshot::SendToAudienceBatch.(mailshot, :recent, 35, 10, 0)
  end

  test "schedules audience_for_track" do
    mailshot = create :mailshot
    track = create :track

    # ###
    # ##
    # Good user with 2 complete solutions in a track
    good_user = create(:user)
    create(:user_track, user: good_user, track:)
    2.times do
      exercise = create(:practice_exercise, :random_slug, track:)
      create :practice_solution, exercise:, user: good_user, completed_at: Time.current
    end

    # ###
    # ##
    # Only 1 completed
    bad_user_1 = create(:user)
    create(:user_track, user: bad_user_1, track:)

    # Completed
    exercise = create(:practice_exercise, :random_slug, track:)
    create :practice_solution, exercise:, user: bad_user_1, completed_at: Time.current

    # Not completed
    exercise = create(:practice_exercise, :random_slug, track:)
    create :practice_solution, exercise:, user: bad_user_1

    ###
    ##
    # Only 1 for this track, but 1 for one other
    bad_user_2 = create(:user)
    create(:user_track, user: bad_user_2, track:)

    # This track
    exercise = create(:practice_exercise, :random_slug, track:)
    create :practice_solution, exercise:, user: bad_user_2, completed_at: Time.current

    # Another track
    exercise = create :practice_exercise, :random_slug, track: create(:track, slug: SecureRandom.uuid)
    create :practice_solution, exercise:, user: bad_user_2, completed_at: Time.current

    User::Mailshot::Send.expects(:call).with(good_user, mailshot)
    User::Mailshot::Send.expects(:call).with(bad_user_1, mailshot).never
    User::Mailshot::Send.expects(:call).with(bad_user_2, mailshot).never

    Mailshot::SendToAudienceBatch.(mailshot, :track, track.slug, 10, 0)
  end

  test "sends via custom mailer for custom_mailer mailshots" do
    mailshot = create :mailshot, slug: "jiki_launch"
    user = create :user, :admin

    User::Mailshot::SendWithCustomMailer.expects(:call).with(user, mailshot)
    User::Mailshot::Send.expects(:call).never

    Mailshot::SendToAudienceBatch.(mailshot, :admins, nil, 10, 0)
  end

  test "sends via generic mailer for normal mailshots" do
    mailshot = create :mailshot
    user = create :user, :admin

    User::Mailshot::Send.expects(:call).with(user, mailshot)
    User::Mailshot::SendWithCustomMailer.expects(:call).never

    Mailshot::SendToAudienceBatch.(mailshot, :admins, nil, 10, 0)
  end

  test "requeues with deserialization error" do
    class TestSender < Mailshot::SendToAudienceBatch # rubocop:disable Lint/ConstantDefinitionInBlock
      # ActiveJob::DeserializationError uses $! so this needs wrapping like this.
      def call
        raise ActiveRecord::RecordNotFound
      rescue StandardError
        raise ActiveJob::DeserializationError
      end
    end

    mailshot = create :mailshot

    TestSender.defer(mailshot, :admins, :foobar, 3, 0)
    assert_raise ActiveJob::DeserializationError do
      perform_enqueued_jobs
    end
  end
end
