class User::CommunicationPreferences < ApplicationRecord
  belongs_to :user, inverse_of: :communication_preferences

  def self.keys = self.mentor_keys + self.student_keys + self.forum_keys + self.achievement_keys + self.misc_keys

  def self.mentor_keys
    %i[
      email_on_student_replied_to_discussion_notification
      email_on_student_finished_discussion_notification
      email_on_student_added_iteration_notification
      email_on_nudge_mentor_to_reply_in_discussion_notification
      email_on_student_timed_out_discussion_notification
    ]
  end

  def self.student_keys
    %i[
      email_on_mentor_started_discussion_notification
      email_on_mentor_replied_to_discussion_notification
      email_on_mentor_finished_discussion_notification
      email_on_automated_feedback_added_notification
      email_on_nudge_student_to_reply_in_discussion_notification
      email_on_mentor_timed_out_discussion_notification
    ]
  end

  def self.forum_keys
    %i[
      email_on_forum_thread_notification
      email_on_forum_post_notification
      email_on_forum_mention_notification
    ]
  end

  def self.achievement_keys
    %i[
      email_on_acquired_badge_notification
      email_on_acquired_trophy_notification
    ]
  end

  def self.misc_keys
    %i[
      email_on_general_update_notification
      email_on_conversation_message_notification
      email_about_fundraising_campaigns
      email_about_events
      receive_onboarding_emails
      receive_product_updates
    ]
  end

  before_create do
    self.token = SecureRandom.compact_uuid
  end
end
