FactoryBot.define do
  factory :forum_post_notification, class: "User::Notifications::ForumPostNotification" do
    user
    params do
      {
        post: create(:forum_post)
      }
    end
  end

  factory :forum_thread_notification, class: "User::Notifications::ForumThreadNotification" do
    user
    params do
      thread = create(:forum_post, number: 1).thread
      {
        thread:,
        watched_category_key: thread.category.key
      }
    end
  end

  factory :forum_mention_notification, class: "User::Notifications::ForumMentionNotification" do
    user
    params do
      {
        post: create(:forum_post)
      }
    end
  end
end
