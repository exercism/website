require "test_helper"

class User::Notification::RetrieveAboutModeratedTest < ActiveSupport::TestCase
  test "finds the notifications about a piece of content" do
    post = create :mentor_discussion_post
    notification = notification_about(post)
    notification_about(create(:mentor_discussion_post))

    assert_equal [notification], User::Notification::RetrieveAboutModerated.(post).to_a
  end

  test "finds the notifications about everything a user wrote, of every kind" do
    author = create :user
    post = create(:mentor_discussion_post, author:)
    comment = create(:solution_comment, author:)
    about_post = notification_about(post)
    about_comment = notification_about(comment)
    notification_about(create(:mentor_discussion_post))

    assert_equal [about_post, about_comment].sort_by(&:id),
      User::Notification::RetrieveAboutModerated.(author).order(:id).to_a
  end

  test "matches the kind of content as well as its id" do
    post = create :mentor_discussion_post
    comment = create :solution_comment
    comment.update_column(:id, post.id)
    notification_about(comment)

    assert_empty User::Notification::RetrieveAboutModerated.(post).to_a
  end

  private
  # Only discussion posts have notifications about them, so other content is attached by hand.
  def notification_about(content)
    create(:notification).tap do |notification|
      notification.update_columns(moderated_content_type: content.class.polymorphic_name, moderated_content_id: content.id)
    end
  end
end
