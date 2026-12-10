require_relative "dev_seed"

# Creates a private conversation for each check in the messages section of
# FORUM_CHECKS.md, as bin/rails messages:seed_dev. Most are read by
# check-pm-maintainer, who can start conversations because maintainers are
# super-trusted. Each conversation has a fixed id from DevSeed::FIRST_CHECK_ID,
# so the list can link to it. Running it again deletes every conversation that
# one of its users is in, and starts afresh. Other conversations stay.
class MessagesDevSeed
  # Everyone but the student is a maintainer, so they can all start
  # conversations with each other. Only an admin can start one with a
  # student, so iHiD starts the student's conversation.
  USERS = {
    "check-pm-maintainer" => [:maintainer],
    "check-pm-student" => [],
    "check-pm-unread-sender" => [:maintainer],
    "check-pm-read-sender" => [:maintainer],
    "check-pm-muted-sender" => [:maintainer],
    "check-pm-long-sender" => [:maintainer],
    "check-pm-group-a" => [:maintainer],
    "check-pm-group-b" => [:maintainer],
    "check-pm-group-c" => [:maintainer],
    "check-pm-rich-sender" => [:maintainer]
  }.freeze

  def run
    raise "messages:seed_dev only runs in development" unless Rails.env.development?

    DevSeed.without_background_jobs do
      create_users!
      clear!
      create_conversations!
      DevSeed.reset_ids!(Conversation)
    end
    "Created #{Conversation.where(id: DevSeed::FIRST_CHECK_ID..).count} conversations to check, " \
      "with #{Conversation::Message.where(conversation_id: DevSeed::FIRST_CHECK_ID..).count} messages."
  end

  private
  def user(handle) = @users[handle] || User.find_by!(handle:)
  def viewer = user("check-pm-maintainer")

  def create_users!
    @users = USERS.to_h { |handle, roles| [handle, DevSeed.user!(handle, roles:)] }
  end

  # Destroying each conversation destroys its messages' references to
  # uploaded images.
  def clear!
    Conversation.where(id: Conversation::Participant.where(user_id: @users.values.map(&:id)).select(:conversation_id)).destroy_all
  end

  # Each conversation starts an hour after the one before, and its messages
  # are ten minutes apart.
  def conversation!(id, starter, others, messages)
    conversation = DevSeed.with_id(Conversation, id) do
      Conversation::Start.(user(starter), others.map { |handle| user(handle) }, messages.first.last)
    end
    messages.drop(1).each { |handle, text| Conversation::Message::Create.(conversation, user(handle), text) }

    started_at = (30 - (id - DevSeed::FIRST_CHECK_ID)).hours.ago
    conversation.messages.order(:id).each_with_index do |message, idx|
      message.update_columns(created_at: started_at + (idx * 10).minutes, updated_at: started_at + (idx * 10).minutes)
    end
    conversation.update_columns(created_at: started_at, last_message_at: conversation.messages.maximum(:created_at))
    conversation
  end

  # Marks the conversation as read by the user up to its nth message, or all
  # of it.
  def read!(conversation, handle, up_to: nil)
    messages = conversation.messages.order(:id)
    message = up_to ? messages.offset(up_to - 1).first : messages.last
    Conversation::UpdateReading.(conversation, user(handle), message.id)
  end

  def create_conversations!
    unread = conversation!(900_001, "check-pm-unread-sender", ["check-pm-maintainer"], [
                             ["check-pm-unread-sender", "Hi! Do you have a minute to look at the Ruby track's new exercise?"],
                             ["check-pm-maintainer", "Sure, send it over."],
                             ["check-pm-unread-sender", "It's the one about parsing log lines."],
                             ["check-pm-unread-sender", "The tests are in the PR."],
                             ["check-pm-unread-sender", "These last three messages are unread."]
                           ])
    read!(unread, "check-pm-maintainer", up_to: 2)

    read = conversation!(900_002, "check-pm-maintainer", ["check-pm-read-sender"], [
                           ["check-pm-maintainer", "Thanks for reviewing my PR yesterday."],
                           ["check-pm-read-sender", "No problem. It looked good."],
                           ["check-pm-maintainer", "I've merged it."],
                           ["check-pm-read-sender", "Great. You've read every message here."]
                         ])
    read!(read, "check-pm-maintainer")
    read!(read, "check-pm-read-sender")

    muted = conversation!(900_003, "check-pm-muted-sender", ["check-pm-maintainer"], [
                            ["check-pm-muted-sender", "This conversation is muted, so it never counts as unread."],
                            ["check-pm-muted-sender", "These two messages haven't been read."]
                          ])
    Conversation::Mute.(muted, viewer)

    long = conversation!(900_004, "check-pm-long-sender", ["check-pm-maintainer"],
      (1..60).map { |n| [n.odd? ? "check-pm-long-sender" : "check-pm-maintainer", "Message #{n} of 60."] })
    read!(long, "check-pm-maintainer", up_to: 30)

    group = conversation!(900_005, "check-pm-maintainer", %w[check-pm-group-a check-pm-group-b check-pm-group-c], [
                            ["check-pm-maintainer", "Welcome, all three of you. This is a group conversation."],
                            ["check-pm-group-a", "Hello from a."],
                            ["check-pm-group-b", "Hello from b."],
                            ["check-pm-group-c", "Hello from c."]
                          ])
    read!(group, "check-pm-maintainer")

    image = UploadedImage.create!(
      user: user("check-pm-rich-sender"),
      file: { io: File.open(Rails.root.join("app", "images", "world-map.png")), filename: "world-map.png", content_type: "image/png" }
    )
    rich = conversation!(900_006, "check-pm-rich-sender", ["check-pm-maintainer"], [
                           ["check-pm-rich-sender", <<~MD],
                             Some **bold**, a [link](https://exercism.org) and a list:

                             - one
                             - two

                             ```ruby
                             puts "Hello, World!"
                             ```
                           MD
                           ["check-pm-rich-sender", "An image:\n\n![A map of the world](#{image.url})"],
                           ["check-pm-rich-sender", "The first version of this message."],
                           ["check-pm-maintainer", "Your own message, which you can edit or delete."],
                           ["check-pm-maintainer", "The first version of your own message."]
                         ])
    messages = rich.messages.order(:id).to_a
    Conversation::Message::Update.(messages[2], "This message was edited by its author.")
    Conversation::Message::Update.(messages[4], "Your own message, which you edited.")
    read!(rich, "check-pm-maintainer")

    student = conversation!(900_007, "iHiD", ["check-pm-student"], [
                              ["iHiD", "Hi! An admin can start a conversation with a student, and the student can reply."]
                            ])
    read!(student, "iHiD")
  end
end
