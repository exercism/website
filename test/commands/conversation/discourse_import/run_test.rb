require "test_helper"

class Conversation::DiscourseImport::RunTest < ActiveSupport::TestCase
  include ConversationDiscourseImportHelpers
  include ActionMailer::TestHelper

  setup do
    create_discourse_schema!
    create :user, :system
    create :user, :ghost
    @alice = create :user, handle: "alice"
    @bob = create :user, handle: "bob"
    @carol = create :user, handle: "carol"
    insert_discourse_user!(1, "alice", @alice)
    insert_discourse_user!(2, "bob", @bob)
    insert_discourse_user!(3, "carol", @carol)
    insert_discourse_user!(-2, "discobot")
  end

  test "merges the topics between the same people into one conversation, in date order" do
    insert_discourse_message_topic!(id: 10, user_ids: [1, 2], raw: "Second topic", created_at: 1.year.ago)
    insert_discourse_message_topic!(id: 11, user_ids: [2, 1], raw: "First topic", created_at: 2.years.ago)
    insert_discourse_post!(id: 1002, topic_id: 10, user_id: 2, raw: "Reply", created_at: 11.months.ago)

    stats = run!

    conversation = Conversation.sole
    assert_equal [@alice, @bob].map(&:id).sort, conversation.users.pluck(:id).sort
    assert_equal ["First topic", "Second topic", "Reply"], conversation.messages.order(:created_at).pluck(:content_markdown)
    assert_equal [@bob, @alice, @bob].map(&:id), conversation.messages.order(:created_at).pluck(:user_id)
    assert_equal [1001, 1101, 1002].sort, conversation.messages.pluck(:discourse_post_id).sort
    assert_equal conversation.messages.maximum(:created_at), conversation.last_message_at
    assert_equal 2, stats[:topics]
    assert_equal 1, stats[:sets_of_people]
    assert_equal 1, stats[:conversations_created]
    assert_equal 3, stats[:messages_imported]
  end

  test "a group is one conversation, separate from the one-to-one conversations" do
    insert_discourse_message_topic!(id: 10, user_ids: [1, 2])
    insert_discourse_message_topic!(id: 11, user_ids: [1, 2, 3])

    run!

    assert_equal 2, Conversation.count
    group = Conversation.find_by(participants_key: Conversation.participants_key_for([@alice, @bob, @carol]))
    assert_equal 3, group.participants.count
  end

  test "leaves out conversations with discobot" do
    insert_discourse_message_topic!(id: 10, user_ids: [-2, 1])
    insert_discourse_message_topic!(id: 11, user_ids: [1, 2])
    insert_discourse_message_topic!(id: 12, user_ids: [1, 2, 3])
    insert_discourse_post!(id: 1202, topic_id: 12, user_id: -2, raw: "Hi, I'm the bot", created_at: 1.year.ago)

    stats = run!

    assert_equal 1, Conversation.count
    assert_equal 2, stats[:topics_with_discobot]
    assert_equal 2, stats[:sets_with_discobot]
  end

  test "leaves out deleted topics and topics that aren't user-to-user messages" do
    insert_discourse_message_topic!(id: 10, user_ids: [1, 2], deleted_at: 1.month.ago)
    insert_discourse_message_topic!(id: 11, user_ids: [1, 2], subtype: "system_message")
    insert_discourse!(:topics, id: 12, title: "Public", archetype: "regular")
    insert_discourse!(:posts, id: 1201, topic_id: 12, post_number: 1, user_id: 1, raw: "Public post")

    stats = run!

    assert_equal 0, Conversation.count
    assert_equal 0, stats[:topics]
  end

  test "leaves out conversations with someone whose Exercism account doesn't exist" do
    insert_discourse_user!(4, "never-signed-in")
    insert_discourse_user!(5, "deleted")
    insert_discourse!(:single_sign_on_records, user_id: 5, external_id: "999999")
    insert_discourse_message_topic!(id: 10, user_ids: [1, 4])
    insert_discourse_message_topic!(id: 11, user_ids: [1, 5])
    insert_discourse_message_topic!(id: 12, user_ids: [1, 2])

    stats = run!

    assert_equal([[@alice, @bob].map(&:id).sort], Conversation.all.map { |c| c.users.pluck(:id).sort })
    assert_equal 2, stats[:topics_with_deleted_accounts]
  end

  test "leaves out deleted posts and posts that aren't normal posts" do
    insert_discourse_message_topic!(id: 10, user_ids: [1, 2])
    insert_discourse_post!(id: 1002, topic_id: 10, user_id: 2, raw: "Deleted", created_at: 1.year.ago,
      deleted_at: 1.month.ago)
    insert_discourse_post!(id: 1003, topic_id: 10, user_id: -1, raw: "", created_at: 1.year.ago, post_type: 3)
    insert_discourse_post!(id: 1004, topic_id: 10, user_id: 2, raw: "Whisper", created_at: 1.year.ago, post_type: 4)

    run!

    assert_equal ["Hello"], Conversation.sole.messages.pluck(:content_markdown)
  end

  test "a message from someone who left and has no Exercism account goes to the ghost user" do
    insert_discourse_user!(4, "left")
    insert_discourse_message_topic!(id: 10, user_ids: [1, 2])
    insert_discourse_post!(id: 1002, topic_id: 10, user_id: 4, raw: "I was here", created_at: 1.year.ago)

    run!

    assert_equal User::GHOST_USER_ID, Conversation::Message.find_by(discourse_post_id: 1002).user_id
  end

  test "imported messages count as read and send no emails" do
    insert_discourse_message_topic!(id: 10, user_ids: [1, 2])
    insert_discourse_post!(id: 1002, topic_id: 10, user_id: 2, raw: "Reply", created_at: 1.year.ago)

    assert_no_enqueued_jobs { run! }

    assert_equal 0, Conversation::CountUnreadConversations.(@alice)
    assert_equal 0, Conversation::CountUnreadConversations.(@bob)
  end

  test "can run again, and only adds what is new" do
    insert_discourse_message_topic!(id: 10, user_ids: [1, 2])
    run!

    insert_discourse_post!(id: 1002, topic_id: 10, user_id: 2, raw: "Later", created_at: 1.year.ago)
    stats = run!

    assert_equal 1, Conversation.count
    assert_equal %w[Hello Later], Conversation.sole.messages.order(:created_at).pluck(:content_markdown)
    assert_equal 0, stats[:conversations_created]
    assert_equal 1, stats[:conversations_updated]
    assert_equal 1, stats[:messages_imported]
    assert_equal 1, stats[:messages_skipped]
  end

  test "refuses to run once a message has been written here" do
    existing = create :conversation, users: [@alice, @bob]
    create :conversation_message, conversation: existing, user: @alice, content_markdown: "New here"
    insert_discourse_message_topic!(id: 10, user_ids: [1, 2], raw: "From Discourse")

    assert_raises(Conversation::DiscourseImport::MessagesInUseError) { run! }

    assert_equal 1, existing.messages.count
  end

  test "a message sent to a group goes to everyone in the group" do
    insert_discourse_message_topic!(id: 10, user_ids: [1])
    insert_discourse!(:topic_allowed_groups, group_id: 5, topic_id: 10)
    insert_discourse!(:group_users, group_id: 5, user_id: 2)
    insert_discourse!(:group_users, group_id: 5, user_id: 3)

    stats = run!

    assert_equal [@alice, @bob, @carol].map(&:id).sort, Conversation.sole.users.pluck(:id).sort
    assert_equal 1, stats[:topics_sent_to_groups]
  end

  test "two Discourse accounts of one person are one person" do
    insert_discourse_user!(4, "alice-again", @alice)
    insert_discourse_message_topic!(id: 10, user_ids: [1, 2])
    insert_discourse_message_topic!(id: 11, user_ids: [4, 2])
    insert_discourse_message_topic!(id: 12, user_ids: [1, 4])

    stats = run!

    assert_equal [@alice, @bob].map(&:id).sort, Conversation.sole.users.pluck(:id).sort
    assert_equal 2, Conversation.sole.messages.count
    assert_equal 1, stats[:topics_with_one_person]
    assert_empty stats[:failures]
  end

  test "mentions name the handle the person has today" do
    @bob.update!(handle: "bob-new")
    insert_discourse_message_topic!(id: 10, user_ids: [1, 2], raw: "Hi @bob, the cost is $$5 or $$6")

    run!

    assert_equal "Hi @bob-new, the cost is $$5 or $$6", Conversation.sole.messages.sole.content_markdown
  end

  test "sends no message notifications or emails, even once the jobs it queued have run" do
    insert_discourse_upload!(id: 7, filename: "screenshot.png", digest: DISCOURSE_UPLOAD_SHA1, extension: "png")
    image = "/uploads/default/original/1X/#{DISCOURSE_UPLOAD_SHA1}.png"
    insert_discourse_message_topic!(id: 10, user_ids: [1, 2], raw: "Hi @bob ![shot](#{image})")
    insert_discourse_post!(id: 1002, topic_id: 10, user_id: 2, raw: "Hi @alice", created_at: 1.year.ago)
    insert_discourse_message_topic!(id: 11, user_ids: [1, 2, 3])
    # Creating the test's users queued their confirmation emails.
    clear_enqueued_jobs

    emails_before = ActionMailer::Base.deliveries.size
    run!
    perform_enqueued_jobs_until_empty

    assert_equal 2, Conversation.count
    assert_empty User::Notification.all
    assert_equal emails_before, ActionMailer::Base.deliveries.size
  end

  test "copies uploaded images into uploaded images once, referenced by each message" do
    insert_discourse_upload!(id: 7, filename: "screenshot.png", digest: DISCOURSE_UPLOAD_SHA1, extension: "png")
    insert_discourse_message_topic!(id: 10, user_ids: [1, 2], raw: "![screenshot|690x388](#{DISCOURSE_UPLOAD_SHORT_URL})")
    insert_discourse_post!(id: 1002, topic_id: 10, user_id: 2, raw: "Again: ![again](#{DISCOURSE_UPLOAD_SHORT_URL})",
      created_at: 1.year.ago)

    stats = run!
    run!

    image = UploadedImage.sole
    first = Conversation::Message.find_by(discourse_post_id: 1001)
    again = Conversation::Message.find_by(discourse_post_id: 1002)
    assert_equal first.user, image.user
    assert_equal "https://forum.exercism.org/uploads/default/original/1X/#{DISCOURSE_UPLOAD_SHA1}.png", image.origin
    assert_equal "image/png", image.file.content_type
    assert_equal "![screenshot](#{image.url})", first.content_markdown
    assert_equal [first.id, again.id].sort, image.references.where(referencer_type: "Conversation::Message").pluck(:referencer_id).sort
    assert_equal 1, stats[:uploads_imported]
  end

  # The conversation is imported in a transaction, and Active Storage uploads
  # the file when that transaction commits, so the file must still be open
  # then.
  test "stores the file of each image it copies" do
    insert_discourse_upload!(id: 7, filename: "screenshot.png", digest: DISCOURSE_UPLOAD_SHA1, extension: "png")
    insert_discourse_message_topic!(id: 10, user_ids: [1, 2], raw: "![screenshot|690x388](#{DISCOURSE_UPLOAD_SHORT_URL})")

    stats = run!

    assert_empty stats[:failures]
    file = UploadedImage.sole.file
    assert file.service.exist?(file.key)
    assert_equal File.binread("#{DISCOURSE_UPLOADS}/default/original/1X/#{DISCOURSE_UPLOAD_SHA1}.png"), file.download
  end

  test "an upload that can't come across stays as its name" do
    insert_discourse_upload!(id: 8, filename: "notes.pdf", digest: "a" * 40, extension: "pdf")
    insert_discourse_message_topic!(id: 10, user_ids: [1, 2],
      raw: "[notes.pdf|attachment](/uploads/default/original/1X/#{'a' * 40}.pdf)")

    stats = run!

    assert_equal "notes.pdf", Conversation::Message.sole.content_markdown
    assert_equal({ ".pdf files" => 1 }, stats[:uploads_left_out])
  end

  test "deleting a conversation releases its images" do
    insert_discourse_upload!(id: 7, filename: "screenshot.png", digest: DISCOURSE_UPLOAD_SHA1, extension: "png")
    insert_discourse_message_topic!(id: 10, user_ids: [1, 2], raw: "![shot](#{DISCOURSE_UPLOAD_SHORT_URL})")
    run!

    Conversation::RemoveUser.(@alice)

    assert_empty UploadedImage.sole.references
    travel 25.hours do
      UploadedImage::DeleteAbandoned.()
    end
    assert_equal 0, UploadedImage.count
  end

  private
  def run! = Conversation::DiscourseImport::Run.(discourse_source, DISCOURSE_UPLOADS)
end
