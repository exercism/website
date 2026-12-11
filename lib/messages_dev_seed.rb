require_relative "dev_seed"

# Creates a private conversation for each check in the messages section of
# FORUM_CHECKS.md, as bin/rails messages:seed_dev. The tester (see
# DevSeed.tester_handle) is in all of them but the last. Each conversation
# has a fixed id from DevSeed::FIRST_CHECK_ID,
# so the list can link to it. Running it again deletes every conversation that
# one of its users is in, and starts afresh. Other conversations stay.
class MessagesDevSeed
  # The senders are maintainers, so they can all start conversations with
  # each other. Only an admin can start one with a student, so check-pm-admin
  # starts the one the tester reads as a student.
  USERS = {
    "check-pm-admin" => [:admin],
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
      DevSeed.with_trusted_tester do |tester|
        @tester = tester
        create_users!
        clear!
        create_conversations!
        DevSeed.reset_ids!(Conversation)
      end
    end
    "Created #{Conversation.where(id: DevSeed::FIRST_CHECK_ID..).count} conversations to check, " \
      "with #{Conversation::Message.where(conversation_id: DevSeed::FIRST_CHECK_ID..).count} messages."
  end

  private
  def user(handle) = @users[handle] || User.find_by!(handle:)
  def tester = @tester.handle
  def viewer = @tester

  def create_users!
    @users = USERS.to_h { |handle, roles| [handle, DevSeed.user!(handle, roles:)] }.merge(tester => @tester)
  end

  # Destroying each conversation destroys its messages' references to
  # uploaded images.
  def clear!
    seeded_ids = @users.values.map(&:id) - [@tester.id]
    Conversation.where(id: Conversation::Participant.where(user_id: seeded_ids).select(:conversation_id)).destroy_all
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
    unread = conversation!(900_001, "check-pm-unread-sender", [tester], [
                             ["check-pm-unread-sender", "Hi! Do you have a minute to look at the Ruby track's new exercise?"],
                             [tester, "Sure, send it over."],
                             ["check-pm-unread-sender", "It's the one about parsing log lines."],
                             ["check-pm-unread-sender", "The tests are in the PR."],
                             ["check-pm-unread-sender", "These last three messages are unread."]
                           ])
    read!(unread, tester, up_to: 2)

    read = conversation!(900_002, tester, ["check-pm-read-sender"], [
                           [tester, "Thanks for reviewing my PR yesterday."],
                           ["check-pm-read-sender", "No problem. It looked good."],
                           [tester, "I've merged it."],
                           ["check-pm-read-sender", "Great. You've read every message here."]
                         ])
    read!(read, tester)
    read!(read, "check-pm-read-sender")

    muted = conversation!(900_003, "check-pm-muted-sender", [tester], [
                            ["check-pm-muted-sender", "This conversation is muted, so it never counts as unread."],
                            ["check-pm-muted-sender", "These two messages haven't been read."]
                          ])
    Conversation::Mute.(muted, viewer)

    long = conversation!(900_004, "check-pm-long-sender", [tester],
      (1..60).map { |n| [n.odd? ? "check-pm-long-sender" : tester, "Message #{n} of 60."] })
    read!(long, tester, up_to: 30)

    group = conversation!(900_005, tester, %w[check-pm-group-a check-pm-group-b check-pm-group-c], [
                            [tester, "Welcome, all three of you. This is a group conversation."],
                            ["check-pm-group-a", "Hello from a."],
                            ["check-pm-group-b", "Hello from b."],
                            ["check-pm-group-c", "Hello from c."]
                          ])
    read!(group, tester)

    image = UploadedImage.create!(
      user: user("check-pm-rich-sender"),
      file: { io: File.open(Rails.root.join("app", "images", "world-map.png")), filename: "world-map.png", content_type: "image/png" }
    )
    long_code = (1..120).map { |n| "puts #{n}" }.join("\n")
    rich = conversation!(900_006, "check-pm-rich-sender", [tester], [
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
                           [tester, "Your own message, which you can edit or delete."],
                           [tester, "The first version of your own message."],
                           ["check-pm-rich-sender", <<~MD],
                             Math inline, [math]\\frac{1}{2}[/math], and as a paragraph of its own:

                             [math]\\sum_{i=1}^{n} i = \\frac{n(n+1)}{2}[/math]

                             An image from another site, which stays a link: ![A cat](https://upload.wikimedia.org/wikipedia/commons/3/3a/Cat03.jpg)

                             <a href="https://exercism.org" class="btn-primary" style="color:red">A link written as HTML</a>
                           MD
                           ["check-pm-rich-sender", "A long code block:\n\n```ruby\n#{long_code}\n```"]
                         ])
    messages = rich.messages.order(:id).to_a
    Conversation::Message::Update.(messages[2], "This message was edited by its author.")
    Conversation::Message::Update.(messages[4], "Your own message, which you edited.")
    read!(rich, tester)

    student = conversation!(900_007, "check-pm-admin", [tester], [
                              ["check-pm-admin", "Hi! An admin can start a conversation with a student, and the student can reply."]
                            ])
    read!(student, "check-pm-admin")

    conversation!(900_008, "check-pm-group-a", ["check-pm-group-b"], [
                    ["check-pm-group-a", "The tester isn't in this conversation, so it is a 404 for them."]
                  ])
  end
end
