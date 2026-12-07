FactoryBot.define do
  factory :forum_post_notification, class: "User::Notifications::ForumPostNotification" do
    user
    params do
      {
        post: create(:forum_post)
      }
    end
  end
end
