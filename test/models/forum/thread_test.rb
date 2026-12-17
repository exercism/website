require "test_helper"

class Forum::ThreadTest < ActiveSupport::TestCase
  test "sets a slug from the title" do
    thread = create :forum_thread, title: "Why won't my Ruby code compile?"

    assert_equal "why-won-t-my-ruby-code-compile", thread.slug
  end

  test "keeps the title as written and renders it" do
    track = create :track, slug: "ruby", title: "Ruby"
    thread = create :forum_thread, title: "Ship it :rocket: with :lang-ruby: <now>"

    assert_equal "Ship it :rocket: with :lang-ruby: <now>", thread.title
    icon = %(<img src="#{track.icon_url}" alt="Ruby" title="Ruby" class="lang-icon">)
    assert_equal "Ship it 🚀 with #{icon} &lt;now&gt;", thread.title_html
    assert_equal "Ship it 🚀 with <now>", thread.title_text

    thread.update!(title: "Done :tada:")
    assert_equal "Done 🎉", thread.title_html
  end

  test "renders the title when saved without validation, as the Discourse import does" do
    thread = build :forum_thread, title: "Imported :wave:", slug: "imported"
    thread.save!(validate: false)

    assert_equal "Imported 👋", thread.reload.title_html
  end

  test "last_post_number stays when the last post is deleted, so its number is never given out again" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    last = Forum::Post::Create.(thread, create(:user), "A reply")

    Forum::Post::Delete.(last)
    reply = Forum::Post::Create.(thread.reload, create(:user), "Another reply")

    assert_equal 3, reply.number
    assert_equal 3, thread.reload.last_post_number
  end

  test "new_for_user? holds for recent threads without a reading" do
    thread = create :forum_thread
    old_thread = create :forum_thread, created_at: 15.days.ago

    assert thread.new_for_user?(nil)
    refute thread.new_for_user?(build(:forum_thread_reading))
    refute old_thread.new_for_user?(nil)
  end

  test "deletable_by? the author while every reply is their own" do
    thread = create :forum_thread
    create(:forum_post, thread:, user: thread.user)
    create(:forum_post, thread:, user: thread.user)

    assert thread.deletable_by?(thread.user)
    refute thread.deletable_by?(create(:user))
    refute thread.deletable_by?(nil)

    create(:forum_post, thread:)
    refute thread.deletable_by?(thread.user)
  end

  test "replied_to_by_others? counts only the replies the author sees as normal" do
    thread = create :forum_thread
    create(:forum_post, thread:, user: thread.user)
    create(:forum_post, thread:, user: thread.user)
    create(:forum_post, thread:, moderation_status: :author_disabled)
    create(:forum_post, thread:, moderation_status: :unchecked_presume_unsafe)
    create(:forum_post, thread:, moderation_status: :flagged)

    refute thread.replied_to_by_others?
    assert thread.deletable_by?(thread.user)
    assert thread.deleted_with_opening_post?

    create(:forum_post, thread:)
    assert thread.replied_to_by_others?
    refute thread.deleted_with_opening_post?
  end

  test "deletable_by? moderators, even after someone else replies" do
    thread = create :forum_thread
    create(:forum_post, thread:)

    assert thread.deletable_by?(create(:user, roles: [:moderator]))
  end

  test "deletable_by? the author of a locked thread" do
    thread = create :forum_thread, locked_at: Time.current

    assert thread.deletable_by?(thread.user)
  end

  test "resolution_markable_by? the author and staff" do
    author = create :user
    thread = create :forum_thread, user: author

    assert thread.resolution_markable_by?(author)
    assert thread.resolution_markable_by?(create(:user, roles: [:moderator]))
    refute thread.resolution_markable_by?(create(:user))
    refute thread.resolution_markable_by?(nil)
  end

  test "pinned_first puts pinned threads first, and latest_first doesn't" do
    old = create :forum_thread, last_posted_at: 2.days.ago
    recent = create :forum_thread, last_posted_at: 1.hour.ago
    pinned = create :forum_thread, last_posted_at: 5.days.ago, pinned_at: 5.days.ago

    assert_equal [pinned, recent, old], Forum::Thread.pinned_first(pinned.category).latest_first.to_a
    assert_equal [recent, old, pinned], Forum::Thread.latest_first.to_a
  end

  test "visible_to? hides a thread waiting for Jev from everyone but its author and moderators" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user, moderation_status: :unchecked_presume_unsafe
    thread = Forum::Thread.includes(:first_post_status).find(thread.id)

    refute thread.visible_to?(nil)
    refute thread.visible_to?(create(:user))
    assert thread.visible_to?(thread.user)
    assert thread.visible_to?(create(:user, roles: [:moderator]))
    assert_empty Forum::Thread.visible_to(create(:user))
    assert_equal [thread], Forum::Thread.visible_to(thread.user).to_a
  end

  test "a thread held only by a flagged opening post is hidden from everyone but its author and moderators" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user, moderation_status: :flagged
    viewer = create :user
    moderator = create :user, roles: [:moderator]

    refute thread.reload.visible_to?(viewer)
    refute thread.visible_to?(nil)
    assert thread.visible_to?(thread.user)
    assert thread.visible_to?(moderator)
    assert_empty Forum::Thread.visible_to(viewer)
    assert_empty Forum::Thread.listed_for(viewer)
    assert_empty Forum::Thread.listed
    assert_equal [thread], Forum::Thread.listed_for(thread.user).to_a
    assert_equal [thread], Forum::Thread.listed_for(moderator).to_a
  end

  test "a disabled author's threads are in nobody's lists, and only moderators can open them" do
    author = create :user
    thread = create :forum_thread, user: author
    create :forum_post, thread:, user: author
    disable_user!(author)
    moderator = create :user, roles: [:moderator]

    refute thread.reload.visible_to?(create(:user))
    assert thread.visible_to?(moderator)
    assert_empty Forum::Thread.listed_for(create(:user))
    assert_empty Forum::Thread.listed_for(moderator)
  end

  test "moderators list a thread held back by an author in purgatory" do
    thread = create :forum_thread, user: create(:user, moderation_status: :purgatory)
    create :forum_post, thread:, user: thread.user

    refute thread.reload.visible
    assert_equal [thread], Forum::Thread.listed_for(create(:user, roles: [:moderator])).to_a
  end

  test "moderators still list a disabled author's thread once others see it" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    create(:forum_post, thread:)
    disable_user!(thread.user)

    assert_equal [thread], Forum::Thread.listed_for(create(:user, roles: [:moderator])).to_a
  end

  test "disabling the author of a flagged thread takes it out of moderators' lists" do
    create :user, :system
    moderator = create :user, roles: [:moderator]
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user, moderation_status: :flagged
    assert_equal [thread], Forum::Thread.listed_for(moderator).to_a

    Moderation::UpdateUserStatus.(thread.user, :disabled, moderator)

    assert_empty Forum::Thread.listed_for(moderator)
    assert thread.reload.visible_to?(moderator)
  end

  test "going into purgatory holds back every thread the author started unless someone else has replied" do
    create :user, :system
    author = create :user
    alone = create :forum_thread, user: author, created_at: 2.days.ago
    create :forum_post, thread: alone, user: author
    replied = create :forum_thread, user: author, created_at: 2.days.ago
    create :forum_post, thread: replied, user: author
    create :forum_post, thread: replied
    Moderation::UpdateUserStatus.(author, :purgatory, User.system_user)
    later = create :forum_thread, user: author
    create :forum_post, thread: later, user: author
    viewer = create :user

    refute alone.reload.visible_to?(viewer)
    refute later.reload.visible_to?(viewer)
    assert replied.reload.visible_to?(viewer)
    assert alone.visible_to?(author.reload)
    assert_equal [replied], Forum::Thread.listed_for(viewer).to_a
    assert_equal [replied], Forum::Thread.listed.to_a
    assert replied.first_post_pending_moderation?

    Moderation::UpdateUserStatus.(author.reload, :approved, create(:user, roles: [:moderator]))
    assert_equal_arrays [alone, replied, later].map(&:id), Forum::Thread.listed_for(viewer).ids
  end

  test "a thread whose opening post is being checked is listed once someone else has replied" do
    create :user, :system
    reader = create :user
    flagged = create :forum_thread
    create :forum_post, thread: flagged, user: flagged.user, moderation_status: :flagged
    waiting = create :forum_thread
    create :forum_post, thread: waiting, user: waiting.user, moderation_status: :unchecked_presume_unsafe

    refute Forum::Thread.listed_for(reader).exists?(flagged.id)
    refute Forum::Thread.visible_to(reader).exists?(waiting.id)
    refute waiting.reload.visible_to?(reader)

    create :forum_post, thread: flagged, user: flagged.user
    refute Forum::Thread.listed_for(reader).exists?(flagged.id)

    [flagged, waiting].each { |thread| create(:forum_post, thread:) }

    assert_equal_arrays [flagged.id, waiting.id], Forum::Thread.listed_for(reader).where(id: [flagged, waiting]).pluck(:id)
    assert_equal_arrays [flagged.id, waiting.id], Forum::Thread.listed.where(id: [flagged, waiting]).pluck(:id)
    assert waiting.reload.visible_to?(reader)
  end

  test "a disabled author's thread is hidden until someone else has a reply others see" do
    reader = create :user
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    create(:forum_post, thread:, moderation_status: :flagged)
    disable_user!(thread.user)

    refute Forum::Thread.visible_to(reader).exists?(thread.id)
    refute thread.reload.visible_to?(reader)

    create(:forum_post, thread:)

    assert Forum::Thread.listed_for(reader).exists?(thread.id)
    assert thread.reload.visible_to?(reader)
    assert thread.first_post_pending_moderation?
  end
end
