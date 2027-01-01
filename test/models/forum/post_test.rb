require "test_helper"

class Forum::PostTest < ActiveSupport::TestCase
  test "renders markdown to html when saved" do
    post = create :forum_post, content_markdown: "Hello **there**"

    assert_equal "<p>Hello <strong>there</strong></p>\n", post.content_html
  end

  test "marks code blocks with their language for highlighting" do
    post = create :forum_post, content_markdown: "```ruby\nputs 1\n```"

    assert_includes post.content_html, '<code class="language-ruby">'
  end

  test "keeps details blocks for spoilers" do
    post = create :forum_post, content_markdown: "<details><summary>Spoiler</summary>\n\nThe answer\n\n</details>"

    assert_includes post.content_html, "<details><summary>Spoiler</summary>"
    assert_includes post.content_html, "<p>The answer</p>"
  end

  test "adds nofollow to links" do
    post = create :forum_post, content_markdown: "[site](https://example.com)"

    assert_includes post.content_html, 'rel="noreferrer nofollow"'
  end

  test "strips scripts" do
    post = create :forum_post, content_markdown: "<script>alert(1)</script>"

    refute_includes post.content_html, "<script>"
  end

  test "keeps headings below the thread title" do
    post = create :forum_post, content_markdown: "# Big\n\n## Smaller"

    assert_includes post.content_html, "<h2"
    assert_includes post.content_html, "<h3"
  end

  test "renders mentions when saved" do
    create :user, handle: "mentioned"
    post = create :forum_post, content_markdown: "Hi @mentioned"

    assert_match %r{<strong class="mention" title="[^"]+">@mentioned</strong>}, post.content_html
  end

  test "render_content_html! re-renders from the markdown" do
    post = create :forum_post, content_markdown: "Hi @later"
    create :user, handle: "later"

    post.render_content_html!

    assert_match %r{<strong class="mention" title="[^"]+">@later</strong>}, post.reload.content_html
  end

  test "editable_by? the author and moderators" do
    post = create :forum_post

    assert post.editable_by?(post.user)
    assert post.editable_by?(create(:user, roles: [:moderator]))
    refute post.editable_by?(create(:user))
    refute post.editable_by?(nil)
  end

  test "editable_by? in a locked thread only moderators" do
    author = create :user
    moderator = create :user, roles: [:moderator]
    thread = create :forum_thread, locked_at: Time.current
    post = create(:forum_post, thread:, user: author)

    refute post.editable_by?(author)
    assert post.editable_by?(moderator)
  end

  test "editable_by? and deletable_by? nobody once it is deleted" do
    post = create :forum_post, number: 1, deleted_at: Time.current

    refute post.editable_by?(post.user)
    refute post.deletable_by?(post.user)
  end

  test "deletable_by? the author of a reply, even in a locked thread, and moderators" do
    thread = create :forum_thread, locked_at: Time.current
    create(:forum_post, thread:, user: thread.user)
    reply = create(:forum_post, thread:)

    assert reply.deletable_by?(reply.user)
    refute reply.deletable_by?(create(:user))
    assert reply.deletable_by?(create(:user, roles: [:moderator]))
  end

  test "deletable_by? the opening post's author and moderators, replies or not" do
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user)
    create(:forum_post, thread:)

    assert first.deletable_by?(thread.user)
    assert first.deletable_by?(create(:user, roles: [:moderator]))
    refute first.deletable_by?(create(:user))
  end

  test "deletes_thread? for the opening post until someone else replies" do
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user)
    create(:forum_post, thread:, user: thread.user)

    assert first.deletes_thread?

    reply = create(:forum_post, thread:)
    refute first.deletes_thread?
    refute reply.deletes_thread?
  end

  test "moderation_reject_consequence says whether rejecting an opening post deletes the thread" do
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user)

    assert_equal :thread_deleted, first.moderation_reject_consequence

    reply = create(:forum_post, thread:)
    assert_equal :opening_post_cleared, first.reload.moderation_reject_consequence
    assert_equal :deleted, reply.moderation_reject_consequence
  end

  test "content_visible_to? nobody once the opening post is deleted" do
    post = create :forum_post, number: 1, deleted_at: Time.current

    refute post.content_visible_to?(create(:user, roles: [:moderator]))
    refute post.content_visible_to?(post.user)
    refute post.content_visible_to?(create(:user))
    refute post.content_visible_to?(nil)
  end

  test "a flagged reply stays the thread's last post, and only its author and moderators read it" do
    create :user, :system
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    reply = create(:forum_post, thread:)
    thread.update!(last_posted_at: reply.created_at, last_post_user: reply.user)

    Moderation::UpdateContentStatus.(reply, :flagged)
    assert_equal reply.user, thread.reload.last_post_user
    assert reply.reload.content_visible_to?(create(:user, roles: [:moderator]))
    assert reply.content_visible_to?(reply.user)
    refute reply.content_visible_to?(create(:user))
    refute reply.shown_to_others?

    Moderation::ApprovePost.(reply, create(:user, roles: [:moderator]))
    assert reply.reload.content_visible_to?(create(:user))
    assert reply.shown_to_others?
  end

  test "listed_for leaves out posts waiting for Jev, apart from the author's own and for moderators, and disabled authors' replies" do
    disabled_user = create(:user)
    thread = create :forum_thread, user: disabled_user
    opening = create :forum_post, thread:, user: disabled_user
    shown = create(:forum_post, thread:)
    waiting = create :forum_post, thread:, moderation_status: :unchecked_presume_unsafe
    unclassified = create :forum_post, thread:, moderation_status: :unclassified
    safe = create :forum_post, thread:, moderation_status: :unchecked_presume_safe
    flagged = create :forum_post, thread:, moderation_status: :flagged
    purgatory = create :forum_post, thread:, user: create(:user, moderation_status: :purgatory)
    create :forum_post, thread:, user: disabled_user
    disable_user!(disabled_user)
    moderator = create(:user, roles: [:moderator])

    assert_equal [opening, shown, safe, flagged, purgatory], thread.posts.listed_for(nil).to_a
    assert_equal [opening, shown, safe, flagged, purgatory], thread.posts.listed_for(create(:user)).to_a
    assert_equal [opening, shown, waiting, safe, flagged, purgatory], thread.posts.listed_for(waiting.user).to_a
    assert_equal [opening, shown, waiting, unclassified, safe, flagged, purgatory], thread.posts.listed_for(moderator).to_a
    thread.posts.each do |post|
      assert_equal thread.posts.listed_for(moderator).include?(post), post.listed_for?(moderator)
      assert_equal thread.posts.listed_for(nil).include?(post), post.listed_for?(nil)
    end
  end

  test "shown_to_others leaves out posts that are waiting, flagged, or by authors in purgatory or disabled" do
    thread = create :forum_thread
    shown = create(:forum_post, thread:)
    safe = create :forum_post, thread:, moderation_status: :unchecked_presume_safe
    create :forum_post, thread:, moderation_status: :unchecked_presume_unsafe
    create :forum_post, thread:, moderation_status: :flagged
    create :forum_post, thread:, user: create(:user, moderation_status: :purgatory)
    create :forum_post, thread:, moderation_status: :author_disabled

    assert_equal [shown, safe], thread.posts.shown_to_others.to_a
  end

  test "rejecting a reply deletes it, and its review items record the rejection" do
    create :user, :system
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    reply = create :forum_post, thread:, moderation_status: :flagged
    Moderation::CreateReviewItem.(reply, reply.user, Moderation::Report.new(reporter: create(:user), reason: "Rude"),
      record: reply)

    Moderation::UpdateContentStatus.(reply, :rejected, actor: create(:user, roles: [:moderator]))

    refute Forum::Post.exists?(reply.id)
    item = ModerationItem.sole
    assert item.state_resolved?
    assert_equal "rejected", item.resolution
  end

  test "rejecting an opening post deletes the thread when nobody else has replied" do
    create :user, :system
    thread = create :forum_thread
    first = create :forum_post, thread:, user: thread.user, moderation_status: :flagged
    create(:forum_post, thread:, user: thread.user)

    Moderation::UpdateContentStatus.(first, :rejected, actor: create(:user, roles: [:moderator]))

    refute Forum::Thread.exists?(thread.id)
  end

  test "rejecting an opening post after someone else replied keeps the thread" do
    create :user, :system
    thread = create :forum_thread
    first = create :forum_post, thread:, user: thread.user, moderation_status: :flagged
    create(:forum_post, thread:)

    Moderation::UpdateContentStatus.(first, :rejected, actor: create(:user, roles: [:moderator]))

    assert Forum::Thread.exists?(thread.id)
    assert first.reload.deleted?
  end

  test "destroying a post however it happens closes its open review items and keeps them" do
    create :user, :system
    reply = create :forum_post
    Moderation::CreateReviewItem.(reply, reply.user, Moderation::Report.new(reporter: create(:user), reason: "Rude"),
      record: reply)

    reply.destroy!

    item = ModerationItem.sole
    assert item.state_resolved?
    assert_equal "deleted", item.resolution
    assert_empty Moderation::RetrieveOpenItems.(:content, moderator: create(:user, roles: [:moderator]))
  end

  test "a trusted author gets the Discourser badge for their first post" do
    user = create :user, moderation_status: :approved
    thread = create :forum_thread

    Forum::Post::Create.(thread, user, "My first post")
    perform_enqueued_jobs

    assert user.reload.has_badge?(:discourser)
  end

  test "an untrusted author gets the Discourser badge once Jev passes their post" do
    user = create :user
    thread = create :forum_thread
    post = create :forum_post, thread:, user:, moderation_status: :unclassified

    Moderation::UpdateContentStatus.(post, :unchecked_presume_unsafe)
    perform_enqueued_jobs
    refute user.reload.has_badge?(:discourser)

    Moderation::UpdateContentStatus.(post, :checked)
    perform_enqueued_jobs
    assert user.reload.has_badge?(:discourser)
  end

  test "a rejected post doesn't give the Discourser badge" do
    user = create :user
    thread = create :forum_thread
    create(:forum_post, thread:)
    post = create :forum_post, thread:, user:, moderation_status: :flagged

    Moderation::UpdateContentStatus.(post, :rejected, actor: create(:user, roles: [:moderator]))
    perform_enqueued_jobs

    refute user.reload.has_badge?(:discourser)
  end

  test "an author gets the Discourser badge when they come out of purgatory" do
    create :user, :system
    user = create :user
    create(:forum_post, user:)
    Moderation::UpdateUserStatus.(user, :purgatory, User.system_user)
    perform_enqueued_jobs
    refute user.reload.has_badge?(:discourser)

    Moderation::UpdateUserStatus.(user, :approved, create(:user, roles: [:moderator]))
    perform_enqueued_jobs
    assert user.reload.has_badge?(:discourser)
  end

  test "the Discourser badge is queued only until the author has it" do
    user = create :user
    create :user_acquired_badge, user:, badge: create(:discourser_badge)
    post = create :forum_post, user:, moderation_status: :unclassified

    assert_no_enqueued_jobs(only: AwardBadgeJob) do
      Moderation::UpdateContentStatus.(post, :skipped)
    end
  end
end
