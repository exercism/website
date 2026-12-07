require "test_helper"

class Forum::DiscourseImport::RunTest < ActiveSupport::TestCase
  include DiscourseImportHelpers

  setup do
    create_discourse_schema!
    Forum::Category::CreateDefaults.()
    create :user, :system
    create :user, :ghost
    @ruby = create :track, slug: "ruby"
    @two_fer = create :practice_exercise, track: @ruby, slug: "two-fer"
    @alice = create :user, handle: "alice"
    @bob = create :user, handle: "bob"
    link_discourse_user!(1, @alice)
    link_discourse_user!(2, @bob)

    insert_discourse_category!(1, "uncategorized")
    insert_discourse_category!(4, "exercism")
    insert_discourse_category!(41, "building-exercism", parent_category_id: 4)
    insert_discourse_category!(5, "programming")
    insert_discourse_category!(10, "ruby", parent_category_id: 5)
    insert_discourse_category!(661, "bootcamp")
  end

  test "imports a topic as a thread with the topic's id, slug and post numbers" do
    insert_discourse_topic!(id: 104_579, user_id: 1, title: "Loops in Ruby", views: 42)
    insert_discourse!(:posts, id: 2, topic_id: 104_579, post_number: 2, user_id: 2, raw: "Use each.", reply_to_post_number: 1,
      created_at: 1.year.ago, updated_at: 1.year.ago)
    insert_discourse!(:posts, id: 3, topic_id: 104_579, post_number: 3, user_id: -1, raw: "", post_type: 3,
      action_code: "closed.enabled")
    insert_discourse!(:posts, id: 4, topic_id: 104_579, post_number: 4, user_id: 1, raw: "Oops", deleted_at: 6.months.ago)

    run!

    thread = Forum::Thread.find(104_579)
    assert_equal "Loops in Ruby", thread.title
    assert_equal "loops-in-ruby", thread.slug
    assert_equal Forum::Category.from_path("using-exercism"), thread.category
    assert_equal @ruby, thread.track
    assert_equal @alice, thread.user
    assert_equal 42, thread.views_count
    assert_equal [1, 2, 4], thread.posts.map(&:number)
    assert_equal 2, thread.posts_count
    assert_equal @bob, thread.last_post_user

    first, reply, deleted = thread.posts
    assert_equal "<p>I am stuck on loops.</p>", first.content_html.strip
    assert_equal first, reply.reply_to_post
    assert_equal @bob, reply.user
    assert deleted.deleted?
    assert_equal 1, Forum::Category.from_path("using-exercism").threads_count
  end

  test "gives posts by people without an Exercism account to the ghost user" do
    gone = create :user
    link_discourse_user!(3, gone)
    gone.destroy!
    insert_discourse_topic!(id: 1, user_id: 3)
    insert_discourse!(:posts, id: 2, topic_id: 1, post_number: 2, user_id: 99, raw: "Never signed in with Exercism")
    insert_discourse!(:posts, id: 3, topic_id: 1, post_number: 3, user_id: nil, raw: "Deleted on Discourse")
    insert_discourse!(:posts, id: 4, topic_id: 1, post_number: 4, user_id: -1, raw: "From the system")

    run!

    assert_equal [User::GHOST_USER_ID, User::GHOST_USER_ID, User::GHOST_USER_ID, User::SYSTEM_USER_ID],
      Forum::Thread.find(1).posts.map(&:user_id)
  end

  test "imports likes, edits and the accepted answer" do
    carol = create :user
    link_discourse_user!(3, carol)
    insert_discourse_topic!(id: 1, user_id: 1, raw: "Second version")
    insert_discourse!(:posts, id: 2, topic_id: 1, post_number: 2, user_id: 2, raw: "The answer")
    insert_discourse!(:post_revisions, post_id: 101, user_id: 2, number: 2,
      modifications: { "raw" => ["First version", "Second version"], "edit_reason" => [nil, "typo"] }.to_yaml)
    insert_discourse!(:post_revisions, post_id: 101, user_id: 1, number: 3, modifications: { "title" => %w[Old New] }.to_yaml)
    insert_discourse!(:post_actions, post_id: 2, user_id: 1)
    insert_discourse!(:post_actions, post_id: 2, user_id: 3)
    insert_discourse!(:post_actions, post_id: 2, user_id: 99)
    insert_discourse!(:post_actions, post_id: 2, user_id: 2, post_action_type_id: 3)
    insert_discourse!(:post_actions, post_id: 2, user_id: 2, deleted_at: 1.day.ago)
    insert_discourse!(:discourse_solved_solved_topics, id: 7, topic_id: 1, answer_post_id: 2, accepter_user_id: 1)
    insert_discourse!(:discourse_solved_topic_answers, solved_topic_id: 7, answer_post_id: 2, accepter_user_id: 1)

    run!

    thread = Forum::Thread.find(1)
    first, answer = thread.posts
    assert_equal answer, thread.resolution_post
    assert_equal [@alice.id, carol.id].sort, answer.likes.pluck(:user_id).sort
    assert_equal 2, answer.likes_count
    assert_equal 2, thread.likes_count
    assert_equal ["First version"], first.revisions.map(&:content_markdown)
    assert_equal [@bob.id], first.revisions.pluck(:user_id)
    assert_equal 1, first.revisions_count
    assert first.edited_at.present?
    assert_nil answer.edited_at
  end

  test "reads the accepted answer from a topic's custom fields on older Discourse versions" do
    connection = ActiveRecord::Base.connection
    connection.execute("DROP TABLE #{DISCOURSE_SCHEMA}.discourse_solved_topic_answers")
    connection.execute("DROP TABLE #{DISCOURSE_SCHEMA}.discourse_solved_solved_topics")
    connection.execute(<<~SQL)
      CREATE TABLE #{DISCOURSE_SCHEMA}.topic_custom_fields (
        id serial PRIMARY KEY, topic_id integer NOT NULL, name varchar NOT NULL, value text,
        created_at timestamp NOT NULL, updated_at timestamp NOT NULL
      )
    SQL
    insert_discourse_topic!(id: 1, user_id: 1)
    insert_discourse!(:posts, id: 2, topic_id: 1, post_number: 2, user_id: 2, raw: "The answer")
    insert_discourse!(:topic_custom_fields, topic_id: 1, name: "accepted_answer_post_id", value: "2",
      created_at: 1.year.ago, updated_at: 1.year.ago)

    run!

    assert_equal 2, Forum::Thread.find(1).resolution_post.number
  end

  test "sets the exercise and the area from the tags" do
    insert_discourse!(:tags, id: 1, name: "two-fer")
    insert_discourse!(:tags, id: 2, name: "problem-specs")
    insert_discourse!(:tags, id: 3, name: "ruby")
    insert_discourse_topic!(id: 1, user_id: 1)
    insert_discourse!(:topic_tags, topic_id: 1, tag_id: 1)
    insert_discourse_topic!(id: 2, user_id: 1, category_id: 41)
    insert_discourse!(:topic_tags, topic_id: 2, tag_id: 2)
    insert_discourse!(:topic_tags, topic_id: 2, tag_id: 3)

    run!

    assert_equal @two_fer, Forum::Thread.find(1).exercise
    assert_equal Forum::Category.from_path("building-exercism/problem-specifications"), Forum::Thread.find(2).category
    assert_equal @ruby, Forum::Thread.find(2).track
  end

  test "leaves out private categories, private messages and category descriptions" do
    insert_discourse_topic!(id: 1, user_id: 1, category_id: 661)
    insert_discourse_topic!(id: 2, user_id: 1, category_id: nil, archetype: "private_message")
    insert_discourse_topic!(id: 3, user_id: 1, title: "About the Ruby category")
    ActiveRecord::Base.connection.execute("UPDATE #{DISCOURSE_SCHEMA}.categories SET topic_id = 3 WHERE id = 10")

    stats = run!

    assert_equal 0, Forum::Thread.count
    assert_equal 1, stats[:left_out]
  end

  test "stops before importing anything if a category has no place" do
    insert_discourse_category!(99, "mystery")
    insert_discourse_topic!(id: 1, user_id: 1)

    error = assert_raises(Forum::DiscourseImport::UnmappedCategoriesError) { run! }

    assert_includes error.message, "mystery"
    assert_equal 0, Forum::Thread.count
  end

  test "closes closed topics when they were closed, and deletes unlisted ones" do
    closed_at = 3.months.ago.change(usec: 0)
    insert_discourse_topic!(id: 1, user_id: 1, closed: true)
    insert_discourse!(:posts, id: 2, topic_id: 1, post_number: 2, user_id: -1, raw: "", post_type: 3,
      action_code: "closed.enabled", created_at: closed_at)
    insert_discourse_topic!(id: 2, user_id: 1, visible: false)

    run!

    assert_equal closed_at, Forum::Thread.find(1).closed_at
    assert Forum::Thread.find(2).deleted?
    assert_equal 1, Forum::Category.from_path("using-exercism").threads_count
  end

  test "copies uploads once and points posts at the copy" do
    insert_discourse!(:uploads, id: 5, user_id: 2, original_filename: "screenshot.png", sha1: DISCOURSE_UPLOAD_SHA1, # rubocop:disable Naming/VariableNumber
      extension: "png", url: "/uploads/default/original/1X/#{DISCOURSE_UPLOAD_SHA1}.png")
    insert_discourse_topic!(id: 1, user_id: 1, raw: "Look: ![screenshot|690x388](#{DISCOURSE_UPLOAD_SHORT_URL})")
    insert_discourse!(:posts, id: 2, topic_id: 1, post_number: 2, user_id: 2, raw: "Same: ![again](#{DISCOURSE_UPLOAD_SHORT_URL})")

    stats = run!
    run!(force: true)

    upload = Forum::Upload.sole
    assert_equal 5, upload.discourse_id
    assert_equal @bob, upload.user
    assert_equal "screenshot.png", upload.file.filename.to_s
    assert_equal 1, stats[:uploads_imported]
    assert_equal "Look: ![screenshot](#{upload.url})", Forum::Thread.find(1).posts.first.content_markdown
  end

  test "can run again without making duplicates, and brings changed topics up to date" do
    insert_discourse_topic!(id: 1, user_id: 1)
    insert_discourse!(:posts, id: 2, topic_id: 1, post_number: 2, user_id: 2, raw: "Reply")
    insert_discourse!(:post_actions, post_id: 2, user_id: 1)
    insert_discourse_topic!(id: 2, user_id: 2)

    run!
    stats = run!

    assert_equal 2, stats[:unchanged]
    assert_equal 0, stats[:imported]
    assert_equal 3, Forum::Post.count
    assert_equal 1, Forum::Like.count

    connection = ActiveRecord::Base.connection
    connection.execute("UPDATE #{DISCOURSE_SCHEMA}.posts SET raw = 'Edited reply', updated_at = now() WHERE id = 2")
    connection.execute("DELETE FROM #{DISCOURSE_SCHEMA}.post_actions")
    stats = run!

    assert_equal 1, stats[:imported]
    assert_equal 1, stats[:unchanged]
    assert_equal "Edited reply", Forum::Post.find_by(discourse_id: 2).content_markdown
    assert_equal 0, Forum::Like.count
    assert_equal 3, Forum::Post.count
  end

  test "imports every topic again with force" do
    insert_discourse_topic!(id: 1, user_id: 1)
    run!

    stats = run!(force: true)

    assert_equal 1, stats[:imported]
    assert_equal 1, Forum::Thread.count
  end

  test "reports a topic whose id a thread on our forum already has, and carries on" do
    create :forum_thread, id: 1
    insert_discourse_topic!(id: 1, user_id: 1)
    insert_discourse_topic!(id: 2, user_id: 1)

    stats = run!

    assert_equal 1, stats[:failed]
    assert_equal 1, stats[:imported]
    assert_equal 1, stats[:failures].first[:topic_id]
    assert_match "ThreadIdTakenError", stats[:failures].first[:error]
  end

  test "moves the thread ids on, so new threads don't take an imported topic's id" do
    insert_discourse_topic!(id: 5000, user_id: 1)

    run!

    assert_operator create(:forum_thread).id, :>, 5000
  end

  private
  def run!(force: false) = Forum::DiscourseImport::Run.(discourse_source, DISCOURSE_UPLOADS, force:)
end
