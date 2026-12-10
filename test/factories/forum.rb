FactoryBot.define do
  factory :forum_thread, class: "Forum::Thread" do
    # Only some categories keep a thread's track (see Forum::Thread).
    category { Forum::Category.find(track ? :programming : :off_topic) }
    user { create :user }
    title { "How do I solve this exercise?" }
    last_posted_at { Time.current }

    # The commands keep a thread's visibility and posts_count as its posts and
    # their authors change, and these factories write them directly.
    after(:create) { |thread| Forum::Thread::UpdateVisibility.(thread) }
  end

  factory :forum_post, class: "Forum::Post" do
    thread { create :forum_thread }
    user { create :user }
    number { thread.reload.last_post_number + 1 }
    content_markdown { "Here is my question." }
    moderation_status { :skipped }

    after(:create) do |post|
      thread = post.thread
      thread.update_columns(
        last_post_number: [thread.last_post_number, post.number].max,
        posts_count: Forum::Post.listed_for(nil).where(thread_id: thread.id).count
      )
      Forum::Thread::UpdateVisibility.(thread)
    end
  end

  factory :forum_draft, class: "Forum::Draft" do
    user { create :user }
    key { "new-thread" }
    content_markdown { "Half written" }
  end

  factory :forum_thread_watch, class: "Forum::ThreadWatch" do
    user { create :user }
    thread { create :forum_thread }
    watching { true }
  end

  factory :forum_category_watch, class: "Forum::CategoryWatch" do
    user { create :user }
    category { Forum::Category.find(:programming) }
  end

  factory :forum_thread_reading, class: "Forum::ThreadReading" do
    user { create :user }
    thread { create :forum_thread }
    last_read_post_number { 1 }
  end
end
