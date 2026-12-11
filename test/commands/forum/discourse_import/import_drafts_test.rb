require "test_helper"

class Forum::DiscourseImport::ImportDraftsTest < ActiveSupport::TestCase
  include DiscourseImportHelpers

  setup do
    create_discourse_schema!
    create :user, :system
    create :user, :ghost
    @ruby = create :track, slug: "ruby"
    @two_fer = create :practice_exercise, track: @ruby, slug: "two-fer"
    @alice = create :user, handle: "alice"
    link_discourse_user!(1, @alice)

    insert_discourse_category!(5, "programming")
    insert_discourse_category!(10, "ruby", parent_category_id: 5)
    insert_discourse_category!(7, "staff")
    insert_discourse!(:tags, id: 1, name: "two-fer")
    insert_discourse_topic!(id: 1, user_id: 1)
  end

  test "imports the newest new topic draft, with its category, track and exercise" do
    insert_draft!("new_topic_1", { action: "createTopic", title: "Older idea", reply: "Old", categoryId: 10 },
      updated_at: 2.months.ago)
    insert_draft!("new_topic_2", { action: "createTopic", title: "Stuck on Two Fer", reply: "I tried :track_ruby:",
                                   categoryId: 10, tags: ["two-fer"] })

    stats = run!

    draft = Forum::Draft.find_by!(user: @alice, key: Forum::Draft::NEW_THREAD_KEY)
    assert_equal "Stuck on Two Fer", draft.title
    assert_equal "I tried :lang-ruby:", draft.content_markdown
    assert_equal Forum::Category.find("programming"), draft.category
    assert_equal "ruby", draft.track_slug
    assert_equal "two-fer", draft.exercise_slug
    assert_equal 1, stats[:drafts_imported]
    assert_equal 1, stats[:drafts_left_out]
  end

  # Drafts are imported outside a transaction, so the file is uploaded as
  # soon as the image is saved.
  test "stores the file of an image that only a draft shows" do
    insert_discourse!(:uploads, id: 5, user_id: 1, original_filename: "screenshot.png", sha1: DISCOURSE_UPLOAD_SHA1, # rubocop:disable Naming/VariableNumber
      extension: "png", url: "/uploads/default/original/1X/#{DISCOURSE_UPLOAD_SHA1}.png")
    insert_draft!("new_topic",
      { action: "createTopic", title: "Look", reply: "![shot](#{DISCOURSE_UPLOAD_SHORT_URL})", categoryId: 10 })

    run!

    file = UploadedImage.sole.file
    assert file.service.exist?(file.key)
    assert_equal File.binread("#{DISCOURSE_UPLOADS}/default/original/1X/#{DISCOURSE_UPLOAD_SHA1}.png"), file.download
  end

  test "keeps the text of a new topic draft for a category that isn't imported" do
    insert_draft!("new_topic", { action: "createTopic", title: "For staff", reply: "Hello", categoryId: 7 })

    run!

    draft = Forum::Draft.sole
    assert_equal "Hello", draft.content_markdown
    assert_nil draft.category
  end

  test "imports reply drafts for imported topics only, and leaves out edits and private messages" do
    insert_draft!("topic_1", { action: "reply", reply: "Half a reply" })
    insert_draft!("topic_999", { action: "reply", reply: "For a topic that wasn't imported" })
    insert_draft!("new_private_message", { action: "privateMessage", reply: "Hi" })
    insert_discourse!(:drafts, user_id: 1, draft_key: "topic_1", data: { action: "edit", reply: "Edit" }.to_json)

    stats = run!

    assert_equal [["reply-1", "Half a reply"]], Forum::Draft.pluck(:key, :content_markdown)
    assert_equal 2, stats[:drafts_left_out]
  end

  test "keeps a draft someone carried on writing here" do
    insert_draft!("topic_1", { action: "reply", reply: "From Discourse" })
    run!
    Forum::Draft::Save.(@alice, "reply-1", { content_markdown: "Written here" })

    run!

    assert_equal "Written here", Forum::Draft.sole.content_markdown
  end

  test "leaves out drafts by people without an Exercism account and empty drafts" do
    insert_discourse!(:drafts, user_id: 99, draft_key: "topic_1", data: { action: "reply", reply: "Ghost" }.to_json)
    insert_draft!("new_topic", { action: "createTopic", title: "", reply: "" })

    run!

    assert_equal 0, Forum::Draft.count
  end

  private
  def insert_draft!(key, data, updated_at: 1.month.ago)
    insert_discourse!(:drafts, user_id: 1, draft_key: key, data: data.to_json, updated_at:)
  end

  def run! = Forum::DiscourseImport::Run.(discourse_source, DISCOURSE_UPLOADS, topic_map_path: DISCOURSE_TOPIC_MAP)
end
