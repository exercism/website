require "test_helper"

class Forum::SerializeThreadSummaryTest < ActiveSupport::TestCase
  test "serializes a thread" do
    freeze_time do
      category = Forum::Category.find(:support_content)
      author = create :user, handle: "alice"
      poster = create :user, handle: "bob"
      thread = create :forum_thread, category:, user: author, last_post_user: poster, title: "Hash defaults",
        posts_count: 3, likes_count: 2, views_count: 7, last_posted_at: Time.current, pinned_at: Time.current,
        participant_ids: [author.id, poster.id]
      exercise = create :practice_exercise, title: "Bob"
      thread.update!(track: exercise.track, exercise:)

      expected = {
        id: thread.id,
        slug: "hash-defaults",
        title: "Hash defaults",
        title_html: "Hash defaults",
        category: {
          id: "support_content", slug: "exercises-and-content", path: "support/exercises-and-content",
          name: "Exercises & Content", is_track_specific: true, is_locale_specific: false,
          parent: { id: "support", slug: "support", path: "support", name: "Bugs, problems and questions" }
        },
        track: { slug: exercise.track.slug, title: exercise.track.title, icon_url: exercise.track.icon_url },
        exercise: {
          slug: exercise.slug, title: "Bob", icon_url: exercise.icon_url,
          url: "/tracks/#{exercise.track.slug}/exercises/#{exercise.slug}"
        },
        locale: nil,
        locale_name: nil,
        author: { handle: "alice", avatar_url: author.avatar_url, flairs: [], reputation: 0, profile_url: nil },
        last_poster: { handle: "bob", avatar_url: poster.avatar_url, flairs: [], reputation: 0, profile_url: nil },
        is_last_post_reply: false,
        participants: [
          { handle: "alice", avatar_url: author.avatar_url, flairs: [], reputation: 0, profile_url: nil },
          { handle: "bob", avatar_url: poster.avatar_url, flairs: [], reputation: 0, profile_url: nil }
        ],
        posts_count: 3,
        likes_count: 2,
        views_count: 7,
        is_resolved: false,
        is_pinned: true,
        is_locked: false,
        created_at: Time.current.iso8601,
        last_posted_at: Time.current.iso8601,
        links: { self: "/forum/t/hash-defaults/#{thread.id}" }
      }

      assert_equal expected, Forum::SerializeThreadSummary.(thread.reload)
    end
  end

  test "has a Translation thread's language" do
    thread = create :forum_thread, category: Forum::Category.find(:support_translation), locale: "pt-BR"

    summary = Forum::SerializeThreadSummary.(thread)

    assert_equal ["pt-BR", "português do Brasil (Brazilian Portuguese)"], summary.values_at(:locale, :locale_name)
    assert summary[:category][:is_locale_specific]
  end

  test "has no author while the opening post is being checked" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user, moderation_status: :flagged

    assert_nil Forum::SerializeThreadSummary.(thread.reload)[:author]
  end

  test "leaves out a participant whose account is gone" do
    thread = create :forum_thread, participant_ids: [0]

    assert_empty Forum::SerializeThreadSummary.(thread)[:participants]
  end

  test "says the last post isn't a reply while it is still the opening post" do
    thread = create :forum_thread, last_posted_at: 1.hour.ago
    opening = create :forum_post, thread:, user: thread.user
    create(:forum_post, thread:)
    thread.update_columns(posts_count: 2, last_post_user_id: thread.user_id, last_posted_at: opening.created_at)

    refute Forum::SerializeThreadSummary.(thread.reload)[:is_last_post_reply]

    # A thread created before its last post was ever worked out has a last post
    # from a moment before the opening post.
    thread.update_columns(last_posted_at: opening.created_at - 0.001)
    refute Forum::SerializeThreadSummary.(thread.reload)[:is_last_post_reply]
  end

  test "says the last post is a reply, even when the starter wrote it" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    reply = create :forum_post, thread:, user: thread.user
    thread.update_columns(posts_count: 2, last_post_user_id: thread.user_id, last_posted_at: reply.created_at)

    assert Forum::SerializeThreadSummary.(thread.reload)[:is_last_post_reply]
  end
end
