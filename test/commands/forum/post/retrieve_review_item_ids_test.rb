require "test_helper"

class Forum::Post::RetrieveReviewItemIdsTest < ActiveSupport::TestCase
  setup do
    create :user, :system
  end

  test "gives moderators the oldest open item of each post in one query" do
    reported = create :forum_post, user: create(:user, roles: [:staff])
    other = create :forum_post, user: create(:user, roles: [:staff])
    quiet = create :forum_post
    first = report!(reported)
    report!(reported)
    other_item = report!(other)
    other_item.close!(state: :dismissed, actor: User.system_user)
    moderator = create :user, roles: [:moderator]

    assert_queries_count(1) do
      assert_equal({ reported.id => first.id }, Forum::Post::RetrieveReviewItemIds.([reported, other, quiet], moderator))
    end
  end

  test "gives everyone else nothing" do
    post = create :forum_post, user: create(:user, roles: [:staff])
    report!(post)

    [nil, create(:user), post.user].each do |viewer|
      assert_empty Forum::Post::RetrieveReviewItemIds.([post], viewer)
    end
  end

  private
  def report!(post)
    Moderation::ReportContent.(post, create(:user, roles: [:staff]), "Rude")
    post.moderation_items.order(:id).last
  end
end
