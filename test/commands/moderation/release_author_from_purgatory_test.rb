require "test_helper"

class Moderation::ReleaseAuthorFromPurgatoryTest < ActiveSupport::TestCase
  setup do
    create :user, :system
    @moderator = create :user, roles: [:moderator]
    @author = create :user, roles: []
    @post = create :mentor_discussion_post, author: @author
    Moderation::Flag.(@post.content_markdown, @author, jev_flagged, record: @post)
  end

  test "takes the author out of purgatory when this post was the only reason" do
    Moderation::ReleaseAuthorFromPurgatory.(@post, @moderator)

    assert @author.reload.moderation_none?
    assert_empty ModerationItem.open_items.where(user: @author)
    action = ModerationAction.where(user: @author).last
    assert_equal [@moderator, "none", Moderation::ReleaseAuthorFromPurgatory::REASON],
      [action.actor, action.action, action.reason]
  end

  test "keeps the author in purgatory when another post is flagged" do
    other_post = create :mentor_discussion_post, author: @author
    Moderation::Flag.(other_post.content_markdown, @author, jev_flagged, record: other_post)

    Moderation::ReleaseAuthorFromPurgatory.(@post, @moderator)

    assert @author.reload.in_purgatory?
  end

  test "keeps the author in purgatory when they were also reported for something else" do
    Moderation::Flag.("Buy my course", @author, report_cause)

    Moderation::ReleaseAuthorFromPurgatory.(@post, @moderator)

    assert @author.reload.in_purgatory?
  end

  test "does nothing for an author who isn't in purgatory" do
    author = create :user, roles: []
    post = create :mentor_discussion_post, author: author

    Moderation::ReleaseAuthorFromPurgatory.(post, @moderator)

    assert author.reload.moderation_none?
    assert_equal 0, ModerationAction.where(user: author).count
  end
end
