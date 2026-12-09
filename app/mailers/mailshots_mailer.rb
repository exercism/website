class MailshotsMailer < ApplicationMailer
  layout false

  # Slugs whose Mailshot maps to a bespoke action on this mailer (with its own
  # template), rather than the generic, DB-content-driven :mailshot action.
  # A Mailshot with one of these slugs is sent via
  # User::Mailshot::SendWithCustomMailer instead of User::Mailshot::Send.
  CUSTOM_MAILER_SLUGS = %w[jiki_launch].freeze

  def mailshot
    @user = params[:user]
    @mailshot = params[:mailshot]
    @unsubscribe_key = @mailshot.email_communication_preferences_key

    bulk_mail(@user, @mailshot.subject)
  end

  def jiki_launch
    @user = params[:user]
    @translator = @user.translator_locales.present?

    subject = "Learn to Build in the LLM Era. Meet Jiki."
    @unsubscribe_key = :receive_product_updates
    bulk_mail(@user, subject)
  end

  private
  # Mailshots are written in English only, so they go out in English whatever
  # language the recipient reads the site in.
  def recipient_locale(_args) = I18n.default_locale
end
