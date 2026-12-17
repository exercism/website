require "test_helper"

class Moderation::SerializePostsToCheckTest < ActiveSupport::TestCase
  test "loads the cards in the same number of queries for one post of each kind or several" do
    moderator = create :user, :admin
    num_queries = lambda do
      items = Moderation::RetrieveOpenItems.(:content, moderator:).to_a
      count_queries { Moderation::SerializePostsToCheck.(items) }
    end

    report_one_of_each!
    for_one = num_queries.()
    3.times { report_one_of_each! }

    assert_equal for_one, num_queries.()
  end

  test "a thread's new title has its own card, with the title it replaced" do
    create :user, :system
    author = create :user, roles: []
    thread = create :forum_thread, user: author, title: "A new title"
    opening = create :forum_post, thread:, user: author
    Moderation::CreateReviewItem.(opening, author, report_cause, record: opening)
    Moderation::CreateReviewItem.(thread, author, jev_flagged, text: "A new title", record: opening, replaced_text: "An old title")
    items = Moderation::RetrieveOpenItems.(:content, moderator: create(:user, :admin)).to_a

    title_card = Moderation::SerializePostsToCheck.(items).find { |card| card[:reject_consequence] == :title_restored }

    assert_equal ["Forum thread title", "A new title", "An old title"],
      title_card.values_at(:label, :content, :replaced_text)
  end

  private
  def report_one_of_each!
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    [
      create(:forum_post, thread:),
      create(:mentor_discussion_post),
      create(:mentor_request),
      create(:solution_comment)
    ].each do |record|
      Moderation::CreateReviewItem.(record, record.moderation_author, report_cause(reporter: create(:user)), record:)
    end
  end

  def count_queries(&)
    count = 0
    counter = ->(*, payload) { count += 1 unless payload[:name].in?(%w[SCHEMA TRANSACTION]) }
    ActiveSupport::Notifications.subscribed(counter, "sql.active_record", &)
    count
  end
end
