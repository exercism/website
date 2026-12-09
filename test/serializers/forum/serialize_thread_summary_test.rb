require "test_helper"

class Forum::SerializeThreadSummaryTest < ActiveSupport::TestCase
  test "serializes a thread" do
    freeze_time do
      category = Forum::Category.find(:support_translation)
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
        category: {
          id: "support_translation", slug: "translation", path: "support/translation", name: "Translation",
          is_track_specific: true,
          parent: { id: "support", slug: "support", path: "support", name: "Bugs, problems and questions" }
        },
        track: { slug: exercise.track.slug, title: exercise.track.title, icon_url: exercise.track.icon_url },
        exercise: {
          slug: exercise.slug, title: "Bob", icon_url: exercise.icon_url,
          url: "/tracks/#{exercise.track.slug}/exercises/#{exercise.slug}"
        },
        author: { handle: "alice", avatar_url: author.avatar_url, flair: nil, reputation: "0", profile_url: nil },
        last_poster: { handle: "bob", avatar_url: poster.avatar_url, flair: nil, reputation: "0", profile_url: nil },
        participants: [
          { handle: "alice", avatar_url: author.avatar_url, flair: nil, reputation: "0", profile_url: nil },
          { handle: "bob", avatar_url: poster.avatar_url, flair: nil, reputation: "0", profile_url: nil }
        ],
        posts_count: 3,
        likes_count: 2,
        views_count: 7,
        is_resolved: false,
        is_pinned: true,
        is_closed: false,
        created_at: Time.current.iso8601,
        last_posted_at: Time.current.iso8601,
        links: { self: "/forum/t/hash-defaults/#{thread.id}" }
      }

      assert_equal expected, Forum::SerializeThreadSummary.(thread.reload)
    end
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
end
