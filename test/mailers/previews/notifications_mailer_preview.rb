class NotificationsMailerPreview < ActionMailer::Preview
  def mentor_started_discussion
    NotificationsMailer.with(
      notification: User::Notifications::MentorStartedDiscussionNotification.first
    ).mentor_started_discussion
  end

  def mentor_replied_to_discussion
    NotificationsMailer.with(
      notification: User::Notifications::MentorRepliedToDiscussionNotification.first
    ).mentor_replied_to_discussion
  end

  def mentor_finished_discussion
    NotificationsMailer.with(
      notification: User::Notifications::MentorFinishedDiscussionNotification.first
    ).mentor_finished_discussion
  end

  def student_replied_to_discussion
    NotificationsMailer.with(
      notification: User::Notifications::StudentRepliedToDiscussionNotification.first
    ).student_replied_to_discussion
  end

  def student_added_iteration
    NotificationsMailer.with(
    notification: User::Notifications::StudentAddedIterationNotification.first
  ).student_added_iteration
  end

  def student_finished_discussion
    NotificationsMailer.with(
      notification: User::Notifications::StudentFinishedDiscussionNotification.first
    ).student_finished_discussion
  end

  def added_to_contributors_page
    NotificationsMailer.with(
      notification: User::Notifications::AddedToContributorsPageNotification.first
    ).added_to_contributors_page
  end

  def acquired_badge
    NotificationsMailer.with(
      notification: User::Notifications::AcquiredBadgeNotification.first
    ).acquired_badge
  end

  def conversation_message
    NotificationsMailer.with(
      notification: User::Notifications::ConversationMessageNotification.last
    ).conversation_message
  end

  def acquired_trophy
    NotificationsMailer.with(
      notification: User::Notifications::AcquiredTrophyNotification.first
    ).acquired_trophy
  end

  def joined_exercism
    NotificationsMailer.with(
      notification: User::Notifications::JoinedExercismNotification.first
    ).joined_exercism
  end

  def nudge_to_request_mentoring
    NotificationsMailer.with(
      notification: User::Notifications::NudgeToRequestMentoringNotification.first
    ).nudge_to_request_mentoring
  end

  def automated_feedback_added
    NotificationsMailer.with(
      notification: User::Notifications::AutomatedFeedbackAddedNotification.first
    ).automated_feedback_added
  end

  def onboarding_product
    NotificationsMailer.with(
      notification: User::Notifications::OnboardingProductNotification.first
    ).onboarding_product
  end

  def onboarding_community
    NotificationsMailer.with(
      notification: User::Notifications::OnboardingCommunityNotification.first
    ).onboarding_community
  end

  def onboarding_insiders
    NotificationsMailer.with(
      notification: User::Notifications::OnboardingInsidersNotification.first
    ).onboarding_insiders
  end

  def eligible_for_insiders_notification
    NotificationsMailer.with(
      notification: User::Notifications::JoinedExercismNotification.first
    ).eligible_for_insiders
  end

  def eligible_for_lifetime_insiders_notification
    NotificationsMailer.with(
      notification: User::Notifications::JoinedExercismNotification.first
    ).eligible_for_lifetime_insiders
  end

  def joined_insiders_notification
    NotificationsMailer.with(
      notification: User::Notifications::JoinedExercismNotification.first
    ).joined_insiders
  end

  def joined_lifetime_insiders_notification
    NotificationsMailer.with(
      notification: User::Notifications::JoinedExercismNotification.first
    ).joined_lifetime_insiders
  end

  def upgraded_to_lifetime_insiders_notification
    NotificationsMailer.with(
      notification: User::Notifications::JoinedExercismNotification.first
    ).upgraded_to_lifetime_insiders
  end

  def expired_insiders_notification
    NotificationsMailer.with(
      notification: User::Notifications::ExpiredInsidersNotification.first
    ).expired_insiders
  end

  def nudge_student_to_reply_in_discussion
    NotificationsMailer.with(
      notification: User::Notifications::NudgeStudentToReplyInDiscussionNotification.first
    ).nudge_student_to_reply_in_discussion
  end

  def nudge_mentor_to_reply_in_discussion
    NotificationsMailer.with(
      notification: User::Notifications::NudgeMentorToReplyInDiscussionNotification.first
    ).nudge_mentor_to_reply_in_discussion
  end

  def mentor_timed_out_discussion_student
    NotificationsMailer.with(
      notification: User::Notifications::MentorTimedOutDiscussionStudentNotification.first
    ).mentor_timed_out_discussion_student
  end

  def mentor_timed_out_discussion_mentor
    NotificationsMailer.with(
      notification: User::Notifications::MentorTimedOutDiscussionMentorNotification.first
    ).mentor_timed_out_discussion_mentor
  end

  def student_timed_out_discussion_student
    NotificationsMailer.with(
      notification: User::Notifications::StudentTimedOutDiscussionStudentNotification.first
    ).student_timed_out_discussion_student
  end

  def student_timed_out_discussion_mentor
    NotificationsMailer.with(
      notification: User::Notifications::StudentTimedOutDiscussionMentorNotification.first
    ).student_timed_out_discussion_mentor
  end

  # The forum previews show the latest posts as if they went to iHiD. Run
  # bin/rails forum:seed_dev first, so there are posts.
  def forum_thread
    post = Forum::Post.not_deleted.where(number: 1).order(:id).last
    NotificationsMailer.with(notification: forum_preview_notification(:forum_thread, post,
      watched_category_key: post.thread.category.key)).forum_thread
  end

  def forum_post
    post = Forum::Post.not_deleted.where.not(number: 1).order(:id).last
    NotificationsMailer.with(notification: forum_preview_notification(:forum_post, post)).forum_post
  end

  def forum_mention
    post = Forum::Post.not_deleted.where.not(number: 1).order(:id).last
    NotificationsMailer.with(notification: forum_preview_notification(:forum_mention, post)).forum_mention
  end

  private
  def forum_preview_notification(type, post, **params)
    "User::Notifications::#{type.to_s.camelize}Notification".constantize.new(
      user: User.find_by(handle: "iHiD") || User.first,
      params: { post:, **params }
    )
  end
end
