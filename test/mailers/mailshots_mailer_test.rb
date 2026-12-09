require "test_helper"

class MailshotsMailerTest < ActionMailer::TestCase
  test "jiki_launch: renders for non-translators" do
    user = create :user

    email = MailshotsMailer.with(user:).jiki_launch
    subject = "Learn to Build in the LLM Era. Meet Jiki."
    assert_email(email, user.email, subject, "jiki_launch", bulk: true)

    refute_includes email.html_part.body.to_s, "You previously signed up to help with translating Exercism"
  end

  test "jiki_launch: shows the translator section for people who signed up to translate" do
    user = create :user
    user.update!(translator_locales: ["fr"])

    email = MailshotsMailer.with(user:).jiki_launch
    subject = "Learn to Build in the LLM Era. Meet Jiki."
    assert_email(email, user.email, subject, "jiki_launch", bulk: true)

    assert_includes email.html_part.body.to_s, "You previously signed up to help with translating Exercism"
  end

  test "mailshot: adds one-click unsubscribe headers for the mailshot's preference" do
    user = create :user
    mailshot = create :mailshot, email_communication_preferences_key: :email_about_events

    email = MailshotsMailer.with(user:, mailshot:).mailshot
    email.deliver_now

    token = user.communication_preferences.token
    expected = "<https://test.exercism.org/api/v2/unsubscribe?key=email_about_events&token=#{token}>"
    assert_equal expected, email["List-Unsubscribe"].value
    assert_equal "List-Unsubscribe=One-Click", email["List-Unsubscribe-Post"].value
  end
end
