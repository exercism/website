FactoryBot.define do
  factory :forum_category, class: "Forum::Category" do
    name { "Category #{SecureRandom.hex(3)}" }
    slug { "category-#{SecureRandom.hex(3)}" }

    trait :staff_only do
      staff_only { true }
    end

    trait :moderators_only_threads do
      moderators_only_threads { true }
    end

    trait :track_specific do
      track_specific { true }
    end
  end

  factory :forum_thread, class: "Forum::Thread" do
    category { create :forum_category }
    user { create :user }
    title { "How do I solve this exercise?" }
    last_posted_at { Time.current }
  end

  factory :forum_post, class: "Forum::Post" do
    thread { create :forum_thread }
    user { create :user }
    number { (thread.posts.maximum(:number) || 0) + 1 }
    content_markdown { "Here is my question." }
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
    category { create :forum_category }
  end

  factory :forum_thread_reading, class: "Forum::ThreadReading" do
    user { create :user }
    thread { create :forum_thread }
    last_read_post_number { 1 }
  end
end
