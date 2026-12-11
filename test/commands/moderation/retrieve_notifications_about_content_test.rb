require "test_helper"

class Moderation::RetrieveNotificationsAboutContentTest < ActiveSupport::TestCase
  test "finds the notifications about a piece of content" do
    post = create :mentor_discussion_post
    notification = notification_about(post)
    notification_about(create(:mentor_discussion_post))

    assert_equal [notification], Moderation::RetrieveNotificationsAboutContent.(post).to_a
  end

  test "matches the kind of content as well as its id" do
    post = create :mentor_discussion_post
    comment = create :solution_comment
    comment.update_column(:id, post.id)
    notification_about(comment)

    assert_empty Moderation::RetrieveNotificationsAboutContent.(post).to_a
  end

  private
  # Only discussion posts have notifications about them, so other content is attached by hand.
  def notification_about(content)
    create(:notification).tap do |notification|
      notification.update_columns(moderated_content_type: content.class.polymorphic_name, moderated_content_id: content.id)
    end
  end
end
