require "test_helper"

class Moderation::FlagTest < ActiveSupport::TestCase
  setup { @system_user = create :user, :system }

  test "flags a maturing author's record and returns flagged" do
    author = maturing_user
    comment = create :solution_comment, author:, content_markdown: "Visit my site"

    status = Moderation::Flag.("Visit my site", author, jev_flagged, record: comment)

    assert_equal :flagged, status
    assert comment.reload.moderation_flagged?
    comment.update!(content_markdown: "Changed")
    item = ModerationItem.last
    assert_equal [comment, author, "Visit my site", "open"], [item.subject, item.user, item.content_snapshot, item.state]
    assert author.reload.moderation_none?
    action = ModerationAction.last
    assert_equal [@system_user, "content_flagged", comment], [action.actor, action.action, action.subject]
  end

  test "flags an untrusted author's record when Jev flags it, and puts them in purgatory" do
    author = create :user, roles: []
    post = create :mentor_discussion_post, author: author

    status = Moderation::Flag.(post.content_markdown, author, jev_flagged, record: post)

    assert_equal :flagged, status
    assert post.reload.moderation_flagged?
    assert author.reload.in_purgatory?
  end

  test "flags a student's request text" do
    request = create :mentor_request

    Moderation::Flag.(request.moderation_text, request.student, jev_flagged, record: request)

    assert request.reload.moderation_flagged?
    assert_equal request.student, ModerationItem.last.user
  end

  test "returns the record's status for approved and rejected records, and creates nothing" do
    %i[approved rejected].each do |status|
      comment = create :solution_comment, moderation_status: status

      assert_equal status, Moderation::Flag.("Text", comment.author, jev_flagged, record: comment)
    end

    assert_equal 0, ModerationItem.count
  end

  test "ignores disabled authors and protected users, and returns the record's status" do
    disabled = create :solution_comment, author: create(:user, moderation_status: :disabled)
    ihid = create :solution_comment, author: create(:user, id: User::IHID_USER_ID)

    [disabled, ihid].each do |comment|
      assert_equal :skipped, Moderation::Flag.("Text", comment.author, jev_flagged, record: comment)
    end

    assert_equal 0, ModerationItem.count
  end

  test "a report on an untrusted author's record puts them in purgatory with the text, and leaves the record" do
    author = create :user, roles: []
    comment = create :solution_comment, author:, content_markdown: "Spammy"

    status = Moderation::Flag.("Spammy", author, report_cause, record: comment)

    assert_equal :skipped, status
    assert author.reload.in_purgatory?
    assert comment.reload.moderation_skipped?
    assert_equal [author, "Spammy"], [ModerationItem.last.subject, ModerationItem.last.content_snapshot]
  end

  test "a trusted author's record gets an item and keeps its status" do
    comment = create :solution_comment, author: create(:user, roles: [:staff])

    status = Moderation::Flag.("Text", comment.author, report_cause, record: comment)

    assert_equal :skipped, status
    assert comment.reload.moderation_skipped?
    assert_equal comment, ModerationItem.last.subject
  end

  test "text with no record from an untrusted author puts them in purgatory with the text, and returns flagged" do
    author = create :user, roles: []

    status = Moderation::Flag.("Buy my course", author, jev_flagged)

    assert_equal :flagged, status
    assert author.reload.in_purgatory?
    item = ModerationItem.last
    assert_equal [author, "Buy my course", "spam"], [item.subject, item.content_snapshot, item.flagged_question]
  end

  test "text with no record from a maturing author makes an item about them, and returns flagged" do
    author = maturing_user

    status = Moderation::Flag.("Buy my course", author, jev_flagged)

    assert_equal :flagged, status
    assert author.reload.moderation_none?
    assert_equal [author, "Buy my course"], [ModerationItem.last.subject, ModerationItem.last.content_snapshot]
  end

  test "text with no record from a trusted author makes an item about them" do
    author = create :user, roles: [:staff]

    assert_equal :flagged, Moderation::Flag.("Buy my course", author, jev_flagged)

    assert_equal [author, "Buy my course"], [ModerationItem.last.subject, ModerationItem.last.content_snapshot]
  end

  test "records the record and Jev's score on the author's item and the record's item" do
    author = create :user, roles: []
    post = create :mentor_discussion_post, author: author, content_markdown: "Buy now"

    Moderation::Flag.("Buy now", author, jev_flagged, record: post)

    user_item = ModerationItem.for_users.sole
    post_item = ModerationItem.for_content.sole
    assert_equal [post, 0.9, "Buy now"], [user_item.record, user_item.score.to_f, user_item.content_snapshot]
    assert_equal [post, post, 0.9], [post_item.subject, post_item.record, post_item.score.to_f]
  end

  test "records the reported record on a purgatory item, with no score" do
    author = create :user, roles: []
    comment = create :solution_comment, author: author

    Moderation::Flag.(comment.content_markdown, author, report_cause, record: comment)

    item = ModerationItem.sole
    assert_equal [author, comment, nil], [item.subject, item.record, item.score]
  end

  test "an item about text that isn't saved has no record" do
    author = maturing_user

    Moderation::Flag.("Visit my site", author, jev_flagged)

    item = ModerationItem.sole
    assert_equal [author, nil, 0.9], [item.subject, item.record, item.score.to_f]
  end

  test "a report flags a forum post whoever wrote it, with one item" do
    [create(:user, roles: [:staff]), maturing_user, create(:user, roles: [])].each do |author|
      post = create :forum_post, user: author

      status = Moderation::Flag.(post.content_markdown, author, report_cause, record: post)

      assert_equal :flagged, status
      assert post.reload.being_checked?
      assert_equal 1, ModerationItem.for_content.where(subject: post).count
    end
  end

  test "a report leaves a forum post by an ignored author alone" do
    post = create :forum_post, user: create(:user, id: User::IHID_USER_ID)

    assert_equal :skipped, Moderation::Flag.("Text", post.user, report_cause, record: post)
    refute post.reload.being_checked?
  end
end
