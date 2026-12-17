# TODO: We should be able to use notification.email_key
# rather than setting unsubscribe keys manually
class NotificationsMailer < ApplicationMailer
  MENTORING_SUBJECT_PREFIX = "[Mentoring]".freeze

  def mentor_started_discussion
    notification = params[:notification]
    @user = notification.user
    @discussion = notification.discussion
    @exercise = @discussion.exercise
    @track = @exercise.track
    setup_advert!

    subject = t(".subject", mentor_handle: @discussion.mentor.handle, track_title: @track.title, exercise_title: @exercise.title)
    @unsubscribe_key = :email_on_mentor_started_discussion_notification
    @title = t(".title")
    transactional_mail(@user, subject)
  end

  def mentor_replied_to_discussion
    notification = params[:notification]
    @user = notification.user
    @discussion = notification.discussion
    @exercise = @discussion.exercise
    @track = @exercise.track
    setup_advert!

    subject = t(".subject", mentor_handle: @discussion.mentor.handle, track_title: @track.title, exercise_title: @exercise.title)
    @unsubscribe_key = :email_on_mentor_replied_to_discussion_notification
    @title = t(".title")
    transactional_mail(@user, subject)
  end

  def student_replied_to_discussion
    notification = params[:notification]
    @user = notification.user
    @discussion = notification.discussion
    @exercise = @discussion.exercise
    @track = @exercise.track
    setup_advert!

    subject = mentoring_subject(".subject", student_handle: @discussion.student.handle, track_title: @track.title,
      exercise_title: @exercise.title)
    @unsubscribe_key = :email_on_student_replied_to_discussion_notification
    @title = t(".title")
    transactional_mail(@user, subject)
  end

  def student_added_iteration
    notification = params[:notification]
    @user = notification.user
    @discussion = notification.discussion
    @iteration = notification.iteration
    @exercise = @discussion.exercise
    @track = @exercise.track
    setup_advert!

    subject = mentoring_subject(".subject", student_handle: @discussion.student.handle, track_title: @track.title,
      exercise_title: @exercise.title)
    @unsubscribe_key = :email_on_student_added_iteration_notification
    @title = t(".title")
    transactional_mail(@user, subject)
  end

  def added_to_contributors_page
    notification = params[:notification]
    @user = notification.user

    subject = t(".subject")
    @unsubscribe_key = :email_on_general_update_notification
    @title = t(".title")
    transactional_mail(@user, subject)
  end

  def acquired_badge
    notification = params[:notification]
    @user = notification.user

    subject = t(".subject")
    @unsubscribe_key = :email_on_acquired_badge_notification
    @title = t(".title")
    transactional_mail(@user, subject)
  end

  def acquired_trophy
    notification = params[:notification]
    @user = notification.user
    @track = notification.track

    subject = t(".subject")
    @unsubscribe_key = :email_on_acquired_trophy_notification
    @title = t(".title")
    transactional_mail(@user, subject)
  end

  def joined_exercism
    notification = params[:notification]
    @user = notification.user

    @hide_header = true
    @unsubscribe_key = :receive_onboarding_emails
    subject = t(".subject")
    transactional_mail(@user, subject)
  end

  def onboarding_product
    notification = params[:notification]
    @user = notification.user

    @unsubscribe_key = :receive_onboarding_emails
    subject = t(".subject")
    transactional_mail(@user, subject)
  end

  def onboarding_community
    notification = params[:notification]
    @user = notification.user

    @unsubscribe_key = :receive_onboarding_emails
    subject = t(".subject")
    transactional_mail(@user, subject)
  end

  def onboarding_insiders
    notification = params[:notification]
    @user = notification.user

    @unsubscribe_key = :receive_onboarding_emails
    subject = t(".subject")
    transactional_mail(@user, subject)
  end

  def nudge_to_request_mentoring
    @notification = params[:notification]
    @user = @notification.user
    @unsubscribe_key = :email_on_nudge_notification

    subject = t(".subject")
    @title = t(".title")
    transactional_mail(@user, subject)
  end

  def student_finished_discussion
    notification = params[:notification]
    @user = notification.user
    @discussion = notification.discussion
    @exercise = @discussion.exercise
    @track = @exercise.track
    setup_advert!

    @unsubscribe_key = :email_on_student_finished_discussion_notification
    @title = t(".title")
    subject = mentoring_subject(".subject", student_handle: @discussion.student.handle, track_title: @track.title,
      exercise_title: @exercise.title)
    transactional_mail(@user, subject)
  end

  def mentor_finished_discussion
    notification = params[:notification]
    @user = notification.user
    @discussion = notification.discussion
    @exercise = @discussion.exercise
    @track = @exercise.track
    setup_advert!

    @unsubscribe_key = :email_on_mentor_finished_discussion_notification
    @title = t(".title")
    subject = mentoring_subject(".subject", mentor_handle: @discussion.mentor.handle, track_title: @track.title,
      exercise_title: @exercise.title)
    transactional_mail(@user, subject)
  end

  def automated_feedback_added
    notification = params[:notification]
    @user = notification.user
    @iteration = notification.iteration
    @exercise = @iteration.exercise
    @track = @iteration.track
    @body_key = notification.essential_feedback? ? '.essential_body_markdown' : '.body_markdown'
    setup_advert!

    @unsubscribe_key = :email_on_automated_feedback_added_notification
    @title = t(".title")
    subject = t(".subject", track_title: @track.title, exercise_title: @exercise.title)
    transactional_mail(@user, subject)
  end

  def eligible_for_insiders
    notification = params[:notification]
    @user = notification.user

    @hide_header = true
    subject = t(".subject")
    transactional_mail(@user, subject)
  end

  def eligible_for_lifetime_insiders
    notification = params[:notification]
    @user = notification.user

    @hide_header = true
    subject = t(".subject")
    transactional_mail(@user, subject)
  end

  def joined_insiders
    notification = params[:notification]
    @user = notification.user

    @hide_header = true
    subject = t(".subject")
    transactional_mail(@user, subject)
  end

  def joined_lifetime_insiders
    notification = params[:notification]
    @user = notification.user

    @hide_header = true
    subject = t(".subject")
    transactional_mail(@user, subject)
  end

  def upgraded_to_lifetime_insiders
    notification = params[:notification]
    @user = notification.user

    @hide_header = true
    subject = t(".subject")
    transactional_mail(@user, subject)
  end

  def expired_insiders
    notification = params[:notification]
    @user = notification.user

    @hide_header = true
    subject = t(".subject")
    transactional_mail(@user, subject)
  end

  def nudge_student_to_reply_in_discussion
    notification = params[:notification]
    @user = notification.user
    @discussion = notification.discussion
    @exercise = @discussion.exercise
    @track = @exercise.track
    @num_days_waiting = notification.num_days_waiting
    @num_days_to_time_out = notification.num_days_to_time_out

    @unsubscribe_key = :email_on_nudge_student_to_reply_in_discussion_notification

    @title = t(".title", num_days_waiting: @num_days_waiting)
    subject = t(".subject", num_days_waiting: @num_days_waiting)
    transactional_mail(@user, subject)
  end

  def nudge_mentor_to_reply_in_discussion
    notification = params[:notification]
    @user = notification.user
    @discussion = notification.discussion
    @exercise = @discussion.exercise
    @track = @exercise.track
    @num_days_waiting = notification.num_days_waiting
    @num_days_to_time_out = notification.num_days_to_time_out

    @unsubscribe_key = :email_on_nudge_mentor_to_reply_in_discussion_notification

    @title = t(".title", num_days_waiting: @num_days_waiting)
    subject = mentoring_subject(".subject", student_handle: @discussion.student.handle, num_days_waiting: @num_days_waiting)
    transactional_mail(@user, subject)
  end

  def mentor_timed_out_discussion_student
    notification = params[:notification]
    @user = notification.user
    @discussion = notification.discussion
    @exercise = @discussion.exercise
    @track = @exercise.track

    @unsubscribe_key = :email_on_mentor_timed_out_discussion_notification

    @title = t(".title")
    subject = t(".subject", track_title: @track.title, exercise_title: @exercise.title)
    transactional_mail(@user, subject)
  end

  def mentor_timed_out_discussion_mentor
    notification = params[:notification]
    @user = notification.user
    @discussion = notification.discussion
    @exercise = @discussion.exercise
    @track = @exercise.track

    @unsubscribe_key = :email_on_mentor_timed_out_discussion_notification

    @title = t(".title")
    subject = mentoring_subject(".subject")
    transactional_mail(@user, subject)
  end

  def student_timed_out_discussion_student
    notification = params[:notification]
    @user = notification.user
    @discussion = notification.discussion
    @exercise = @discussion.exercise
    @track = @exercise.track

    @unsubscribe_key = :email_on_student_timed_out_discussion_notification

    @title = t(".title")
    subject = t(".subject", track_title: @track.title, exercise_title: @exercise.title)
    transactional_mail(@user, subject)
  end

  def student_timed_out_discussion_mentor
    notification = params[:notification]
    @user = notification.user
    @discussion = notification.discussion
    @exercise = @discussion.exercise
    @track = @exercise.track

    @unsubscribe_key = :email_on_student_timed_out_discussion_notification

    @title = t(".title")
    subject = mentoring_subject(".subject")
    transactional_mail(@user, subject)
  end

  # A message deleted before the email goes out sends nothing.
  def conversation_message
    notification = params[:notification]
    @message = notification.message
    return unless @message

    @user = notification.user
    @sender = @message.user
    @conversation_url = notification.url
    @message_html = email_safe_html(@message.content_html)
    @message_text = email_text(@message_html)

    subject = t(".subject", sender_handle: @sender.handle)
    @unsubscribe_key = :email_on_conversation_message_notification
    @title = t(".title", sender_handle: @sender.handle)
    transactional_mail(@user, subject)
  end

  # The Unwatch link opens the thread, which asks the reader to confirm. It
  # works without signing in, because its token says who and what (see
  # Forum::UnwatchToken). For a new thread, it offers to stop watching the
  # category, or the part of it that they watch.
  def forum_thread
    notification = params[:notification]
    @watched_list_name = notification.watched_list_name
    forum_mail(notification, unwatch_token: Forum::UnwatchToken.generate(notification.user, notification.thread,
      notification.watched_category, notification.watched_filter), title_params: { watched_name: @watched_list_name })
  end

  def forum_post
    notification = params[:notification]
    forum_mail(notification, unwatch_token: Forum::UnwatchToken.generate(notification.user, notification.thread, nil))
  end

  # Someone mentioned may not watch the thread, so there is nothing to unwatch.
  def forum_mention = forum_mail(params[:notification], unwatch_token: nil)

  def setup_advert!
    @advert = Partner::Advert.for_track(@track)
  end

  def mentoring_subject(key, **) = "#{MENTORING_SUBJECT_PREFIX} #{t(key, **)}"

  private
  def forum_mail(notification, unwatch_token:, title_params: {})
    @user = notification.user
    post = notification.post
    thread = post.thread
    @i18n_params = notification.i18n_params
    @title = t(".title", **title_params)
    # What the _forum_email partial shows.
    @forum_email = {
      title: @title,
      intro: t(".intro", **@i18n_params),
      excerpt: CGI.unescapeHTML(ActionController::Base.helpers.strip_tags(email_safe_html(post.content_html))).squish.
        truncate(400),
      view_url: notification.url,
      unwatch_url: unwatch_token && forum_thread_url(thread.slug, thread, unwatch: unwatch_token)
    }

    @unsubscribe_key = notification.email_communication_preferences_key.to_sym
    transactional_mail(@user, t(".subject", **@i18n_params))
  end

  # Every email that shows a post or a message puts its content through this,
  # so the email never gives away a spoiler or a collapsed <details> block.
  def email_safe_html(html) = Markdown::HideSpoilers.(html, t("notifications_mailer.spoiler_hidden"))

  # Links keep their address, as "the docs (https://...)", because the text
  # part has nothing to click.
  def email_text(html)
    fragment = Loofah.fragment(html.to_s)
    fragment.css("a[href]").each do |link|
      link.add_next_sibling(Nokogiri::XML::Text.new(" (#{link['href']})", fragment.document)) unless link.text.strip == link["href"]
    end
    fragment.to_text(encode_special_chars: false).gsub(/\n{3,}/, "\n\n").strip
  end
end
