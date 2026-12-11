require "test_helper"

class Moderation::RetrieveNotificationsAboutUserTest < ActiveSupport::TestCase
  test "finds the notifications about everything a user wrote, of every kind" do
    author = create :user
    about_post = notification_about(create(:mentor_discussion_post, author:))
    about_comment = notification_about(create(:solution_comment, author:))
    notification_about(create(:mentor_discussion_post))

    assert_equal [about_post, about_comment].sort_by(&:id),
      Moderation::RetrieveNotificationsAboutUser.(author).order(:id).to_a
  end

  test "finds nothing for a user who wrote nothing" do
    notification_about(create(:mentor_discussion_post))

    assert_empty Moderation::RetrieveNotificationsAboutUser.(create(:user)).to_a
  end

  test "looks up each kind of content with the moderated content index" do
    author = create :user
    notification_about(create(:mentor_discussion_post, author:))

    plan = User::Notification.transaction do
      # A table this small would otherwise get a sequential scan.
      User::Notification.connection.execute("SET LOCAL enable_seqscan = off")
      sql = Moderation::RetrieveNotificationsAboutUser.(author).unread.to_sql
      User::Notification.connection.select_values("EXPLAIN #{sql}").join("\n")
    end

    assert_equal Moderation.content_classes.size, plan.scan("idx_user_notifications_on_moderated_content").size
    refute_includes plan, "Seq Scan on user_notifications"
  end

  private
  # Only discussion posts have notifications about them, so other content is attached by hand.
  def notification_about(content)
    create(:notification).tap do |notification|
      notification.update_columns(moderated_content_type: content.class.polymorphic_name, moderated_content_id: content.id)
    end
  end
end
