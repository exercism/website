require "test_helper"

class Forum::SerializeThreadSummaryTest < ActiveSupport::TestCase
  test "serializes a thread" do
    freeze_time do
      parent = create :forum_category, slug: "programming", track_specific: true
      category = create :forum_category, slug: "ruby", name: "Ruby", parent: parent
      author = create :user, handle: "alice"
      poster = create :user, handle: "bob"
      thread = create :forum_thread, category:, user: author, last_post_user: poster, title: "Hash defaults",
        posts_count: 3, likes_count: 2, views_count: 7, last_posted_at: Time.current, pinned_at: Time.current
      exercise = create :practice_exercise, title: "Bob"
      thread.update!(track: exercise.track, exercise:)

      expected = {
        id: thread.id,
        slug: "hash-defaults",
        title: "Hash defaults",
        category: {
          id: category.id, slug: "ruby", path: "programming/ruby", name: "Ruby", is_track_specific: true,
          parent: { id: parent.id, slug: "programming", path: "programming", name: parent.name }
        },
        track: { slug: exercise.track.slug, title: exercise.track.title },
        exercise: { slug: exercise.slug, title: "Bob" },
        author: { handle: "alice", avatar_url: author.avatar_url, flair: nil, reputation: "0", profile_url: nil },
        last_poster: { handle: "bob", avatar_url: poster.avatar_url, flair: nil, reputation: "0", profile_url: nil },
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
end
