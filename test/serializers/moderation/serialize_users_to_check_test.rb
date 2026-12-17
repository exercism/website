require "test_helper"

class Moderation::SerializeUsersToCheckTest < ActiveSupport::TestCase
  setup { @system_user = create :user, :system }

  test "serializes a user in purgatory with the record that Jev flagged and their other writing" do
    travel_to Time.utc(2026, 12, 3, 9, 0, 0)
    user = create :user, handle: "bob", roles: [], reputation: 3, created_at: Time.utc(2026, 11, 1)
    create(:user_profile, user:)
    earlier = create :solution_comment, author: user, content_markdown: "An earlier comment"
    post = create :mentor_discussion_post, author: user, content_markdown: "Buy now"
    Moderation::Flag.(post.content_markdown, user, jev_flagged, record: post)
    item = ModerationItem.for_users.last

    users = serialize

    assert_empty users[:flagged]
    expected = {
      handle: "bob",
      name: user.name,
      avatar_url: user.avatar_url,
      is_in_purgatory: true,
      since: "2026-12-03T09:00:00Z",
      joined_at: "2026-11-01T00:00:00Z",
      trust_level: :untrusted,
      reputation: 3,
      content_counts: [
        { label: "Mentoring post", count: 1 },
        { label: "Solution comment", count: 1 },
        { label: "Mentoring request", count: 0 },
        { label: "Forum post", count: 0 }
      ],
      reasons: [{
        id: item.id,
        source: "jev",
        reason: "Our classifier flagged this as spam (score 0.9)",
        flagged_question: "spam",
        score: 0.9,
        content: "Buy now",
        context: post.moderation_context,
        record: { label: "Mentoring post", url: nil, posted_at: post.created_at.iso8601 },
        reporter: nil,
        created_at: "2026-12-03T09:00:00Z"
      }],
      actions: Moderation::SerializeActions.(ModerationAction.where(user:).order(id: :desc)),
      recent_content: [{
        label: "Solution comment",
        text: "An earlier comment",
        created_at: "2026-12-03T09:00:00Z",
        url: earlier.moderation_url
      }],
      links: {
        profile: "/profiles/bob",
        approve: "/api/v2/moderation/users/bob/approve",
        disable: "/api/v2/moderation/users/bob/disable",
        dismiss: nil
      }
    }
    assert_equal [expected], users[:in_purgatory]
    assert_equal ["Put in purgatory", "Flagged a post"], users[:in_purgatory].first[:actions].pluck(:description)
  end

  test "serializes each item about a user outside purgatory as a flagged user that can be dismissed" do
    mentor = maturing_user
    first = Moderation::CreateReviewItem.(mentor, mentor, jev_flagged, text: "First reply")
    second = Moderation::CreateReviewItem.(mentor, mentor, report_cause(reason: "Rude"), text: "Second reply")

    users = serialize

    assert_empty users[:in_purgatory]
    assert_equal [mentor.handle, mentor.handle], users[:flagged].pluck(:handle)
    assert_equal([[first.id], [second.id]], users[:flagged].map { |user| user[:reasons].pluck(:id) })
    assert_equal([dismiss_link(first), dismiss_link(second)], users[:flagged].map { |user| user[:links][:dismiss] })
    assert_equal :maturing, users[:flagged].first[:trust_level]
  end

  test "loads the cards' lists in the same number of queries for one user or several" do
    moderator = create :user, roles: [:moderator]
    num_queries = lambda do
      users = Moderation::RetrieveUsersInPurgatory.().to_a
      items = Moderation::RetrieveOpenItems.(:users, moderator:).to_a
      users.each(&:trust_level)

      count_queries { Moderation::SerializeUsersToCheck.(users, items, moderator:) }
    end

    flag_user_with_content!
    for_one = num_queries.()
    3.times { flag_user_with_content! }

    assert_equal for_one, num_queries.()
  end

  private
  def serialize
    moderator = create :user, roles: [:moderator]
    Moderation::SerializeUsersToCheck.(
      Moderation::RetrieveUsersInPurgatory.().to_a,
      Moderation::RetrieveOpenItems.(:users, moderator:).to_a,
      moderator:
    )
  end

  def flag_user_with_content!
    user = create :user, roles: []
    create :mentor_discussion_post, author: user
    Moderation::FlagUser.(user, jev_flagged, text: "Buy now")
  end

  def count_queries(&)
    count = 0
    counter = ->(*, payload) { count += 1 unless payload[:name].in?(%w[SCHEMA TRANSACTION]) }
    ActiveSupport::Notifications.subscribed(counter, "sql.active_record", &)
    count
  end

  def dismiss_link(item) = "/api/v2/moderation/items/#{item.id}/dismiss"
end
