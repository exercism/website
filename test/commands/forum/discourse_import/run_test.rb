require "test_helper"

class Forum::DiscourseImport::RunTest < ActiveSupport::TestCase
  include DiscourseImportHelpers
  include ActionMailer::TestHelper

  setup do
    create_discourse_schema!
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
    insert_discourse_category!(662, "level-1", parent_category_id: 661)
    insert_discourse_category!(7, "staff")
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
    assert_equal Forum::Category.find("programming"), thread.category
    assert_equal @ruby, thread.track
    assert_equal @alice, thread.user
    assert_equal 42, thread.views_count
    assert_equal [1, 2], thread.posts.map(&:number)
    assert_equal 2, thread.posts_count
    # Discourse gave out number 4, so it isn't given out again, but the last post everyone sees is 2.
    assert_equal [4, 2], [thread.last_post_number, thread.last_visible_post_number]
    assert_equal @bob, thread.last_post_user

    first, reply = thread.posts
    assert_equal "<p>I am stuck on loops.</p>", first.content_html.strip
    assert_equal first, reply.reply_to_post
    assert_equal @bob, reply.user
  end

  test "leaves out deleted and hidden replies" do
    insert_discourse_topic!(id: 1, user_id: 1)
    insert_discourse!(:posts, id: 2, topic_id: 1, post_number: 2, user_id: 2, raw: "Gone", deleted_at: 1.month.ago)
    insert_discourse!(:posts, id: 3, topic_id: 1, post_number: 3, user_id: 2, raw: "Spam", hidden: true)
    insert_discourse!(:posts, id: 4, topic_id: 1, post_number: 4, user_id: 2, raw: "(post deleted by author)",
      user_deleted: true)
    insert_discourse!(:posts, id: 5, topic_id: 1, post_number: 5, user_id: 2, raw: "Kept")
    insert_discourse!(:posts, id: 6, topic_id: 1, post_number: 6, user_id: 2, raw: "Gone too", deleted_at: 1.day.ago)

    run!

    thread = Forum::Thread.find(1)
    assert_equal [1, 5], thread.posts.map(&:number)
    assert_equal 2, thread.posts_count
    assert_equal 6, thread.last_post_number
  end

  test "keeps a deleted opening post's place with no content, as when its author deletes it here" do
    insert_discourse!(:topics, id: 1, title: "Loops in Ruby", slug: "loops-in-ruby", user_id: 1, category_id: 10)
    insert_discourse!(:posts, id: 101, topic_id: 1, post_number: 1, user_id: 1, raw: "(post deleted by author)",
      user_deleted: true, updated_at: 1.month.ago)
    insert_discourse!(:posts, id: 2, topic_id: 1, post_number: 2, user_id: 2, raw: "A reply")
    insert_discourse!(:post_actions, post_id: 101, user_id: 2)

    run!

    first, reply = Forum::Thread.find(1).posts
    assert first.deleted?
    assert_equal "", first.content_markdown
    assert_equal 0, first.likes_count
    assert_equal "A reply", reply.content_markdown
    # The deleted opening post still counts, so the thread shows one reply.
    assert_equal 2, Forum::Thread.find(1).posts_count
  end

  test "leaves out deleted topics, and removes one that an earlier run imported" do
    insert_discourse_topic!(id: 1, user_id: 1, deleted_at: 1.month.ago)
    insert_discourse_topic!(id: 2, user_id: 1)

    stats = run!

    refute Forum::Thread.exists?(1)
    assert_equal 1, stats[:left_out]

    ActiveRecord::Base.connection.execute("UPDATE #{DISCOURSE_SCHEMA}.topics SET deleted_at = now(), updated_at = now() WHERE id = 2")
    run!

    refute Forum::Thread.exists?(2)
    assert_equal 0, Forum::Post.count
  end

  test "leaves out the announcement that the forum was moving" do
    insert_discourse_topic!(id: 107_614, user_id: 1)
    insert_discourse_topic!(id: 2, user_id: 1)

    stats = run!

    refute Forum::Thread.exists?(107_614)
    assert Forum::Thread.exists?(2)
    assert_equal 1, stats[:left_out]
  end

  test "leaves out deleted topics in categories that Discourse has since deleted" do
    insert_discourse_topic!(id: 1, user_id: 1, category_id: 999, deleted_at: 1.month.ago)
    insert_discourse_topic!(id: 2, user_id: 1)

    stats = run!

    refute Forum::Thread.exists?(1)
    assert Forum::Thread.exists?(2)
    assert_equal 1, stats[:left_out]
    assert_equal 0, stats[:failed]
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

  test "sets the track and the exercise from the tags" do
    insert_discourse!(:tags, id: 1, name: "two-fer")
    insert_discourse!(:tags, id: 3, name: "ruby")
    insert_discourse_topic!(id: 1, user_id: 1)
    insert_discourse!(:topic_tags, topic_id: 1, tag_id: 1)
    insert_discourse_topic!(id: 2, user_id: 1, category_id: 41)
    insert_discourse!(:topic_tags, topic_id: 2, tag_id: 3)

    run!

    assert_equal @two_fer, Forum::Thread.find(1).exercise
    assert_equal Forum::Category.find("building"), Forum::Thread.find(2).category
    assert_equal @ruby, Forum::Thread.find(2).track
  end

  test "puts a topic in the topic map where the map says" do
    insert_discourse_topic!(id: 900, user_id: 1, category_id: 1)

    stats = run!

    thread = Forum::Thread.find(900)
    assert_equal Forum::Category.find("support_content"), thread.category
    assert_equal @ruby, thread.track
    assert_equal @two_fer, thread.exercise
    assert_empty stats[:topic_map_slugs_not_found]
  end

  test "drops a track or an exercise from the topic map that doesn't exist, and reports it" do
    insert_discourse_topic!(id: 901, user_id: 1)
    insert_discourse_topic!(id: 902, user_id: 1)

    stats = run!

    assert_equal Forum::Category.find("programming"), Forum::Thread.find(901).category
    assert_nil Forum::Thread.find(901).track
    assert_equal @ruby, Forum::Thread.find(902).track
    assert_nil Forum::Thread.find(902).exercise
    assert_equal({ "track no-such-track" => 1, "exercise no-such-track/no-such-exercise" => 1,
                   "exercise ruby/no-such-exercise" => 1 }, stats[:topic_map_slugs_not_found])
  end

  test "keeps a topic map's track in a category without a track filter" do
    map = Tempfile.new(["topic_map", ".jsonl"])
    map.write({ id: 905, category: "support_other", track: "ruby" }.to_json)
    map.close
    insert_discourse_topic!(id: 905, user_id: 1)

    stats = Forum::DiscourseImport::Run.(discourse_source, DISCOURSE_UPLOADS, topic_map_path: map.path)

    assert_equal Forum::Category.find("support_other"), Forum::Thread.find(905).category
    assert_equal @ruby, Forum::Thread.find(905).track
    assert_empty stats[:topic_map_slugs_not_found]
  ensure
    map&.unlink
  end

  test "keeps a topic in the topic map out, or in Bootcamp, if its Discourse category says so" do
    insert_discourse_topic!(id: 903, user_id: 1, category_id: 7)
    insert_discourse_topic!(id: 904, user_id: 1, category_id: 662)

    run!

    refute Forum::Thread.exists?(903)
    assert_equal Forum::Category.find("bootcamp"), Forum::Thread.find(904).category
  end

  test "stops before importing anything if the topic map names a category we don't have" do
    map = Tempfile.new(["topic_map", ".jsonl"])
    map.write(%({"id":1,"category":"using_exercism","track":null,"exercise":null}\n))
    map.close
    insert_discourse_topic!(id: 1, user_id: 1)

    error = assert_raises(Forum::DiscourseImport::UnmappedCategoriesError) do
      Forum::DiscourseImport::Run.(discourse_source, DISCOURSE_UPLOADS, topic_map_path: map.path)
    end

    assert_includes error.message, "using_exercism"
    assert_equal 0, Forum::Thread.count
  ensure
    map&.unlink
  end

  test "sends translation topics to Translation" do
    insert_discourse_category!(30, "i18n")
    insert_discourse_category!(31, "i18n-hu", parent_category_id: 30)
    insert_discourse_category!(32, "i18n-pt-br", parent_category_id: 30)
    insert_discourse_topic!(id: 1, user_id: 1, category_id: 31)
    insert_discourse_topic!(id: 2, user_id: 1, category_id: 32)
    insert_discourse_topic!(id: 3, user_id: 1, category_id: 30)
    [1, 2, 3].each { |id| insert_discourse!(:posts, id: (id * 100) + 2, topic_id: id, post_number: 2, user_id: 2, raw: "A reply.") }

    run!

    assert_equal [Forum::Category.find("support_translation")], Forum::Thread.where(id: [1, 2, 3]).map(&:category).uniq
    assert_equal({ 1 => "hu", 2 => "pt-BR", 3 => nil }, Forum::Thread.where(id: [1, 2, 3]).to_h { |t| [t.id, t.locale] })
  end

  test "imports every thread unpinned, and unpins one that an earlier run imported as pinned" do
    insert_discourse_topic!(id: 1, user_id: 1, pinned_at: 1.year.ago)

    run!
    assert_nil Forum::Thread.find(1).pinned_at

    Forum::Thread.find(1).update_columns(pinned_at: Time.current)
    run!(force: true)
    assert_nil Forum::Thread.find(1).pinned_at
  end

  test "leaves out translation topics that nobody replied to" do
    insert_discourse_category!(30, "i18n")
    insert_discourse_category!(31, "i18n-de", parent_category_id: 30)
    insert_discourse_topic!(id: 1, user_id: 1, category_id: 31)
    insert_discourse_topic!(id: 2, user_id: 1, category_id: 31)
    insert_discourse!(:posts, id: 202, topic_id: 2, post_number: 2, user_id: 2, raw: "A reply.")
    insert_discourse_topic!(id: 3, user_id: 1, category_id: 31)
    insert_discourse!(:posts, id: 302, topic_id: 3, post_number: 2, user_id: 2, raw: "Gone.", deleted_at: 1.year.ago)
    insert_discourse_topic!(id: 4, user_id: 1, category_id: 41)

    stats = run!

    assert_equal [2, 4], Forum::Thread.order(:id).pluck(:id)
    assert_equal 2, stats[:left_out]
  end

  test "leaves out private categories, private messages and category descriptions" do
    insert_discourse_topic!(id: 1, user_id: 1, category_id: 7)
    insert_discourse_topic!(id: 2, user_id: 1, category_id: nil, archetype: "private_message")
    insert_discourse_topic!(id: 3, user_id: 1, title: "About the Ruby category")
    ActiveRecord::Base.connection.execute("UPDATE #{DISCOURSE_SCHEMA}.categories SET topic_id = 3 WHERE id = 10")

    stats = run!

    assert_equal 0, Forum::Thread.count
    assert_equal 1, stats[:left_out]
  end

  test "moves every bootcamp category into the Bootcamp category" do
    insert_discourse_topic!(id: 1, user_id: 1, category_id: 661)
    insert_discourse_topic!(id: 2, user_id: 1, category_id: 662)

    run!

    bootcamp = Forum::Category.find("bootcamp")
    assert_equal :bootcamp, bootcamp.audience
    assert_equal [bootcamp], Forum::Thread.where(id: [1, 2]).map(&:category).uniq
  end

  test "imports polls with their final results" do
    insert_discourse_topic!(id: 1, user_id: 1,
      raw: "Games night?\n\n[poll type=regular results=always]\n* Friday\n* Saturday\n[/poll]")
    insert_discourse!(:polls, id: 1, post_id: 101, name: "poll")
    insert_discourse!(:poll_options, id: 1, poll_id: 1, html: "Friday")
    insert_discourse!(:poll_options, id: 2, poll_id: 1, html: "Saturday", anonymous_votes: 1)
    insert_discourse!(:poll_votes, poll_id: 1, poll_option_id: 1, user_id: 1)
    insert_discourse!(:poll_votes, poll_id: 1, poll_option_id: 2, user_id: 2)

    run!

    assert_equal "Games night?\n\n**Poll from the old forum (closed)**\n\n- Friday: 1 vote (50%)\n- Saturday: 2 votes (100%)\n\n" \
                 "2 people voted.", Forum::Thread.find(1).posts.first.content_markdown
  end

  test "brings a vote on a poll over on the next run" do
    insert_discourse_topic!(id: 1, user_id: 1, raw: "[poll]\n* Yes\n[/poll]")
    insert_discourse!(:polls, id: 1, post_id: 101)
    insert_discourse!(:poll_options, id: 1, poll_id: 1, html: "Yes")
    run!

    insert_discourse!(:poll_votes, poll_id: 1, poll_option_id: 1, user_id: 1, created_at: Time.current, updated_at: Time.current)
    stats = run!

    assert_equal 1, stats[:imported]
    assert_includes Forum::Thread.find(1).posts.first.content_markdown, "- Yes: 1 vote (100%)"
  end

  test "leaves out uploads that aren't images, and reports every one in Discourse" do
    insert_discourse!(:uploads, id: 7, user_id: 2, original_filename: "setup.exe", sha1: "b" * 40, # rubocop:disable Naming/VariableNumber
      extension: "exe", url: "/uploads/default/original/1X/#{'b' * 40}.exe")
    insert_discourse!(:uploads, id: 8, user_id: 2, original_filename: "notes.pdf", sha1: "c" * 40, # rubocop:disable Naming/VariableNumber
      extension: "pdf", url: "/uploads/default/original/1X/#{'c' * 40}.pdf")
    insert_discourse!(:uploads, id: 9, user_id: 2, original_filename: "gone.png", sha1: "d" * 40, # rubocop:disable Naming/VariableNumber
      extension: "png", url: "/uploads/default/original/1X/#{'d' * 40}.png")
    insert_discourse_topic!(id: 1, user_id: 2, raw: "[setup.exe|attachment](/uploads/default/original/1X/#{'b' * 40}.exe) " \
      "![gone](/uploads/default/original/1X/#{'d' * 40}.png)")

    stats = run!

    assert_equal 0, UploadedImage.count
    assert_equal "setup.exe gone", Forum::Thread.find(1).posts.first.content_markdown
    assert_equal({ ".exe files" => 1, "missing files" => 1 }, stats[:uploads_left_out])
    assert_equal({ "exe" => 1, "pdf" => 1 }, stats[:non_image_uploads])
  end

  test "stops before importing anything if a category has no place" do
    insert_discourse_category!(99, "mystery")
    insert_discourse_topic!(id: 1, user_id: 1)

    error = assert_raises(Forum::DiscourseImport::UnmappedCategoriesError) { run! }

    assert_includes error.message, "mystery"
    assert_equal 0, Forum::Thread.count
  end

  test "locks closed topics from when they were closed, and leaves out unlisted ones" do
    closed_at = 3.months.ago.change(usec: 0)
    insert_discourse_topic!(id: 1, user_id: 1, closed: true)
    insert_discourse!(:posts, id: 2, topic_id: 1, post_number: 2, user_id: -1, raw: "", post_type: 3,
      action_code: "closed.enabled", created_at: closed_at)
    insert_discourse_topic!(id: 2, user_id: 1, visible: false)

    run!

    assert_equal closed_at, Forum::Thread.find(1).locked_at
    refute Forum::Thread.exists?(2)
  end

  test "copies uploads once and points posts at the copy" do
    insert_discourse!(:uploads, id: 5, user_id: 2, original_filename: "screenshot.png", sha1: DISCOURSE_UPLOAD_SHA1, # rubocop:disable Naming/VariableNumber
      extension: "png", url: "/uploads/default/original/1X/#{DISCOURSE_UPLOAD_SHA1}.png")
    insert_discourse_topic!(id: 1, user_id: 1, raw: "Look: ![screenshot|690x388](#{DISCOURSE_UPLOAD_SHORT_URL})")
    insert_discourse!(:posts, id: 2, topic_id: 1, post_number: 2, user_id: 2, raw: "Same: ![again](#{DISCOURSE_UPLOAD_SHORT_URL})")

    stats = run!
    run!(force: true)

    upload = UploadedImage.sole
    assert_equal 5, upload.discourse_id
    assert_equal @bob, upload.user
    assert_equal "screenshot.png", upload.file.filename.to_s
    assert_equal 1, stats[:uploads_imported]
    assert_equal "Look: ![screenshot](#{upload.url})", Forum::Thread.find(1).posts.first.content_markdown
    assert_equal [upload], Forum::Thread.find(1).posts.map { |post| post.uploaded_images.sole }.uniq
  end

  # The topic is imported in a transaction, and Active Storage uploads the
  # file when that transaction commits, so the copy of the file must still be
  # there then.
  test "stores the file of each image it copies" do
    insert_discourse!(:uploads, id: 5, user_id: 2, original_filename: "screenshot.png", sha1: DISCOURSE_UPLOAD_SHA1, # rubocop:disable Naming/VariableNumber
      extension: "png", url: "/uploads/default/original/1X/#{DISCOURSE_UPLOAD_SHA1}.png")
    insert_discourse_topic!(id: 1, user_id: 1, raw: "Look: ![screenshot|690x388](#{DISCOURSE_UPLOAD_SHORT_URL})")

    stats = run!

    assert_empty stats[:failures]
    file = UploadedImage.sole.file
    assert file.service.exist?(file.key)
    assert_equal File.binread("#{DISCOURSE_UPLOADS}/default/original/1X/#{DISCOURSE_UPLOAD_SHA1}.png"), file.download
  end

  test "records an image that only an earlier version of a post shows" do
    insert_discourse!(:uploads, id: 5, user_id: 2, original_filename: "screenshot.png", sha1: DISCOURSE_UPLOAD_SHA1, # rubocop:disable Naming/VariableNumber
      extension: "png", url: "/uploads/default/original/1X/#{DISCOURSE_UPLOAD_SHA1}.png")
    insert_discourse_topic!(id: 1, user_id: 1, raw: "No image now")
    insert_discourse!(:post_revisions, post_id: 101, user_id: 1, number: 2,
      modifications: { "raw" => ["Look: ![screenshot](#{DISCOURSE_UPLOAD_SHORT_URL})", "No image now"] }.to_yaml)

    run!

    assert_equal [UploadedImage.sole], Forum::Thread.find(1).posts.first.uploaded_images.to_a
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

  test "stops before importing anything if the database has no notifications" do
    ActiveRecord::Base.connection.execute("DROP TABLE #{DISCOURSE_SCHEMA}.notifications")
    insert_discourse_topic!(id: 1, user_id: 1)

    assert_raises(Forum::DiscourseImport::MissingNotificationsError) { run! }

    assert_equal 0, Forum::Thread.count
  end

  test "refuses to run once a thread has been written here" do
    create :forum_thread
    insert_discourse_topic!(id: 1, user_id: 1)

    assert_raises(Forum::DiscourseImport::ForumInUseError) { run! }

    refute Forum::Thread.exists?(discourse_id: 1)
  end

  test "refuses to run once a post has been written in an imported thread" do
    insert_discourse_topic!(id: 1, user_id: 1)
    run!
    create :forum_post, thread: Forum::Thread.find(1)

    assert_raises(Forum::DiscourseImport::ForumInUseError) { run! }
  end

  test "stops before importing anything if a restricted Discourse category would go somewhere everyone sees" do
    ActiveRecord::Base.connection.execute("UPDATE #{DISCOURSE_SCHEMA}.categories SET read_restricted = TRUE WHERE id = 4")
    insert_discourse_topic!(id: 1, user_id: 1, category_id: 41)

    error = assert_raises(Forum::DiscourseImport::UnmappedCategoriesError) { run! }

    assert_includes error.message, "exercism/building-exercism"
    assert_equal 0, Forum::Thread.count
  end

  test "imports a restricted Discourse category into a category only some people see" do
    ActiveRecord::Base.connection.execute("UPDATE #{DISCOURSE_SCHEMA}.categories SET read_restricted = TRUE WHERE id IN (7, 661)")
    insert_discourse_topic!(id: 1, user_id: 1, category_id: 662)

    run!

    assert_equal Forum::Category.find("bootcamp"), Forum::Thread.find(1).category
  end

  test "removes a thread whose topic was made private, moved to a category that stays out, or removed" do
    insert_discourse_topic!(id: 1, user_id: 1)
    insert_discourse_topic!(id: 2, user_id: 1)
    insert_discourse_topic!(id: 3, user_id: 1)
    insert_discourse_topic!(id: 4, user_id: 1)
    run!

    connection = ActiveRecord::Base.connection
    connection.execute("UPDATE #{DISCOURSE_SCHEMA}.topics SET archetype = 'private_message', updated_at = now() WHERE id = 1")
    connection.execute("UPDATE #{DISCOURSE_SCHEMA}.topics SET category_id = 7, updated_at = now() WHERE id = 2")
    connection.execute("DELETE FROM #{DISCOURSE_SCHEMA}.topics WHERE id = 3")
    stats = run!

    assert_equal [4], Forum::Thread.pluck(:id)
    assert_equal 3, stats[:removed]
    assert_equal 1, stats[:unchanged]
  end

  test "keeps a thread whose topic failed this time" do
    insert_discourse_topic!(id: 1, user_id: 1)
    run!

    ActiveRecord::Base.connection.execute("UPDATE #{DISCOURSE_SCHEMA}.topics SET updated_at = now() WHERE id = 1")
    Forum::DiscourseImport::ImportTopic.stubs(:call).raises("Broken")
    stats = run!

    assert_equal 1, stats[:failed]
    assert_equal 0, stats[:removed]
    assert Forum::Thread.exists?(1)
  end

  test "leaves out both sides of an edit that staff hid" do
    insert_discourse_topic!(id: 1, user_id: 1, raw: "Fourth")
    insert_discourse!(:post_revisions, post_id: 101, user_id: 1, number: 2, modifications: { "raw" => %w[First Second] }.to_yaml)
    insert_discourse!(:post_revisions, post_id: 101, user_id: 1, number: 3, modifications: { "raw" => %w[Second Secret] }.to_yaml,
      hidden: true)
    insert_discourse!(:post_revisions, post_id: 101, user_id: 1, number: 4, modifications: { "raw" => %w[Secret Fourth] }.to_yaml)

    run!

    post = Forum::Post.find_by(discourse_id: 101)
    assert_equal ["First"], post.revisions.map(&:content_markdown)
    assert_equal 1, post.revisions_count
  end

  test "brings no edit history across if only staff could see it on Discourse" do
    insert_discourse!(:site_settings, name: "edit_history_visible_to_public", data_type: 5, value: "f",
      created_at: 1.year.ago, updated_at: 1.year.ago)
    insert_discourse_topic!(id: 1, user_id: 1, raw: "Second")
    insert_discourse!(:post_revisions, post_id: 101, user_id: 1, number: 2, modifications: { "raw" => %w[First Second] }.to_yaml)

    run!

    post = Forum::Post.find_by(discourse_id: 101)
    assert_empty post.revisions
    assert_nil post.edited_at
  end

  test "works out each thread's People column" do
    insert_discourse_topic!(id: 1, user_id: 1)
    insert_discourse!(:posts, id: 2, topic_id: 1, post_number: 2, user_id: 2, raw: "Reply")

    run!

    thread = Forum::Thread.find(1)
    assert_equal [@alice.id, @bob.id], thread.participant_ids
    assert_equal @bob, thread.last_post_user
  end

  test "mentions name the handle the person has today" do
    insert_discourse!(:users, id: 1, username: "alice", username_lower: "alice")
    @alice.update!(handle: "alice-new")
    create :user, handle: "alice"
    insert_discourse_topic!(id: 1, user_id: 2, raw: "Thanks @alice and @nobody")

    run!

    assert_equal "Thanks @alice-new and @nobody", Forum::Post.find_by(discourse_id: 101).content_markdown
  end

  test "moves the thread ids on, so new threads don't take an imported topic's id" do
    insert_discourse_topic!(id: 5000, user_id: 1)

    run!

    assert_operator create(:forum_thread).id, :>, 5000
  end

  test "gives the scored people reputation for the imported thread, earned on the day of its last post" do
    insert_discourse!(:users, id: 1, username: "Alice", username_lower: "alice")
    insert_discourse!(:users, id: 2, username: "Bob", username_lower: "bob")
    insert_discourse_topic!(id: 104_579, user_id: 1, title: "Loops in Ruby", category_id: 10)
    insert_discourse!(:posts, id: 2, topic_id: 104_579, post_number: 2, user_id: 2, raw: "Use each.",
      created_at: Time.utc(2024, 3, 5, 12), updated_at: Time.utc(2024, 3, 5, 12))
    scores = write_scores!({ topic_id: 104_579, url: "https://forum.exercism.org/t/loops-in-ruby/104579", points: { "Bob" => 5 } })

    stats = run!(reputation_scores_path: scores.path)

    thread = Forum::Thread.find(104_579)
    token = @bob.reputation_tokens.sole
    assert_instance_of User::ReputationTokens::ForumHelpToken, token
    assert_equal [thread.id, thread.slug], [token.thread_id, token.thread_slug]
    assert_equal :solved, token.level
    assert_equal 5, token.value
    assert_equal Date.new(2024, 3, 5), token.earned_on
    assert_equal @ruby, token.track
    assert_empty @alice.reputation_tokens
    assert_equal 1, stats[:reputation_tokens_created]
  ensure
    scores&.unlink
  end

  test "links each token to the imported thread's page on this forum" do
    insert_discourse!(:users, id: 2, username: "Bob", username_lower: "bob")
    insert_discourse_topic!(id: 104_579, user_id: 1, title: "Loops in Ruby")
    scores = write_scores!({ topic_id: 104_579, points: { "Bob" => 1 } })

    run!(reputation_scores_path: scores.path)

    thread = Forum::Thread.find(104_579)
    url = @bob.reputation_tokens.sole.rendering_data[:internal_url]
    assert_equal Exercism::Routes.forum_thread_url(thread.slug, thread), url
    assert_equal "/forum/t/loops-in-ruby/104579", URI(url).path
  ensure
    scores&.unlink
  end

  test "maps each level and finds usernames whatever their case" do
    carol = create :user
    link_discourse_user!(3, carol)
    insert_discourse!(:users, id: 1, username: "Alice", username_lower: "alice")
    insert_discourse!(:users, id: 2, username: "Bob", username_lower: "bob")
    insert_discourse!(:users, id: 3, username: "Carol", username_lower: "carol")
    insert_discourse_topic!(id: 1, user_id: 1)
    scores = write_scores!({ topic_id: 1, points: { "alice" => 1, "BOB" => 3, "Carol" => 5 } })

    run!(reputation_scores_path: scores.path)

    assert_equal :positive, @alice.reputation_tokens.sole.level
    assert_equal :significant, @bob.reputation_tokens.sole.level
    assert_equal :solved, carol.reputation_tokens.sole.level
  ensure
    scores&.unlink
  end

  test "skips and counts people who can't be mapped, and topics that weren't imported" do
    insert_discourse!(:users, id: 2, username: "Bob", username_lower: "bob")
    insert_discourse!(:users, id: 99, username: "NoAccount", username_lower: "noaccount")
    insert_discourse!(:users, id: -1, username: "system", username_lower: "system")
    insert_discourse_topic!(id: 1, user_id: 1)
    scores = write_scores!(
      { topic_id: 1, points: { "Bob" => 3, "NoAccount" => 3, "system" => 1, "nobody" => 5 } },
      { topic_id: 2, points: { "Bob" => 5 } }
    )

    stats = run!(reputation_scores_path: scores.path)

    assert_equal 1, User::ReputationToken.count
    assert_equal :significant, @bob.reputation_tokens.sole.level
    assert_equal 1, stats[:reputation_tokens_created]
    assert_equal 3, stats[:reputation_people_not_found]
    assert_equal 1, stats[:reputation_topics]
    assert_equal 1, stats[:reputation_topics_not_imported]
  ensure
    scores&.unlink
  end

  test "marks every imported thread as awarded, scored or not, so the hourly job never scores it" do
    insert_discourse!(:users, id: 2, username: "Bob", username_lower: "bob")
    insert_discourse_topic!(id: 1, user_id: 1)
    insert_discourse_topic!(id: 2, user_id: 1)
    scores = write_scores!({ topic_id: 1, points: { "Bob" => 1 } })

    run!(reputation_scores_path: scores.path)

    assert Forum::Thread.find(1).reputation_awarded?
    assert Forum::Thread.find(2).reputation_awarded?
    assert_empty Forum::Thread.awaiting_reputation
  ensure
    scores&.unlink
  end

  test "sends no forum or message notifications or emails, even once the jobs it queued have run" do
    insert_discourse!(:users, id: 1, username: "Alice", username_lower: "alice")
    insert_discourse!(:users, id: 2, username: "Bob", username_lower: "bob")
    insert_discourse!(:uploads, id: 5, user_id: 2, original_filename: "screenshot.png", sha1: DISCOURSE_UPLOAD_SHA1, # rubocop:disable Naming/VariableNumber
      extension: "png", url: "/uploads/default/original/1X/#{DISCOURSE_UPLOAD_SHA1}.png")
    insert_discourse_topic!(id: 1, user_id: 1, raw: "Help, @bob! ![screenshot](#{DISCOURSE_UPLOAD_SHORT_URL})")
    insert_discourse!(:posts, id: 2, topic_id: 1, post_number: 2, user_id: 2, raw: "@alice, use each. ![x](https://example.com/x.png)",
      reply_to_post_number: 1)
    insert_discourse!(:post_actions, post_id: 2, user_id: 1)
    insert_discourse!(:discourse_solved_solved_topics, id: 7, topic_id: 1, answer_post_id: 2, accepter_user_id: 1)
    insert_discourse!(:discourse_solved_topic_answers, solved_topic_id: 7, answer_post_id: 2, accepter_user_id: 1)
    insert_discourse_topic!(id: 2, user_id: 2, category_id: 41)
    insert_discourse!(:topic_users, user_id: 1, topic_id: 1, last_read_post_number: 2, notification_level: 3)
    insert_discourse!(:topic_users, user_id: 2, topic_id: 1, last_read_post_number: 1, notification_level: 0)
    insert_discourse!(:category_users, user_id: 1, category_id: 661, notification_level: 3)
    insert_discourse!(:category_users, user_id: 2, category_id: 661, notification_level: 4)
    insert_discourse!(:drafts, user_id: 1, draft_key: "topic_1", data: { reply: "Thanks @bob" }.to_json)
    scores = write_scores!({ topic_id: 1, points: { "Bob" => 5, "Alice" => 1 } })
    # Creating the test's users queued their confirmation emails.
    clear_enqueued_jobs

    emails_before = ActionMailer::Base.deliveries.size
    emails = []
    record_email = ->(*, payload) { emails << [payload[:mailer], payload[:action].to_s] }
    ActiveSupport::Notifications.subscribed(record_email, "process.action_mailer") do
      run!(reputation_scores_path: scores.path)
      # A second run removes the thread whose topic is gone.
      ActiveRecord::Base.connection.execute("DELETE FROM #{DISCOURSE_SCHEMA}.posts WHERE topic_id = 2")
      ActiveRecord::Base.connection.execute("DELETE FROM #{DISCOURSE_SCHEMA}.topics WHERE id = 2")
      run!(force: true, reputation_scores_path: scores.path)
      perform_enqueued_jobs_until_empty
    end

    refute Forum::Thread.exists?(2)
    assert_equal 2, User::ReputationToken.count
    assert_only_badge_notifications_and_emails(emails, ActionMailer::Base.deliveries.size - emails_before)
  ensure
    scores&.unlink
  end

  # emails holds the mailer and method of each email built, as [mailer, method].
  def assert_only_badge_notifications_and_emails(emails, delivered_count)
    badge_types = %w[User::Notifications::AcquiredBadgeNotification User::Notifications::AddedToContributorsPageNotification]
    assert_empty User::Notification.where.not(type: badge_types)

    badge_emails = [%w[NotificationsMailer acquired_badge], %w[NotificationsMailer added_to_contributors_page]]
    assert_equal emails.size, delivered_count
    assert_empty emails - badge_emails
    refute_includes emails.map(&:last), "conversation_message"
    assert_empty emails.map(&:last).grep(/forum/)
  end

  test "gives no token twice when it runs again" do
    insert_discourse!(:users, id: 2, username: "Bob", username_lower: "bob")
    insert_discourse_topic!(id: 1, user_id: 1)
    scores = write_scores!({ topic_id: 1, points: { "Bob" => 3 } })
    run!(reputation_scores_path: scores.path)

    stats = run!(force: true, reputation_scores_path: scores.path)

    assert_equal 1, @bob.reputation_tokens.count
    assert_equal 3, @bob.reload.reputation
    assert_equal 0, stats[:reputation_tokens_created]
    assert_equal 1, stats[:reputation_tokens_existing]
  ensure
    scores&.unlink
  end

  test "stops before importing anything if the scores file has a value that isn't a level" do
    insert_discourse_topic!(id: 1, user_id: 1)
    scores = write_scores!({ topic_id: 1, points: { "Bob" => 2 } })

    assert_raises(Forum::DiscourseImport::ReputationScores::InvalidPointsError) do
      run!(reputation_scores_path: scores.path)
    end

    assert_equal 0, Forum::Thread.count
  ensure
    scores&.unlink
  end

  private
  def run!(force: false, reputation_scores_path: nil) = Forum::DiscourseImport::Run.(discourse_source, DISCOURSE_UPLOADS,
    force:, topic_map_path: DISCOURSE_TOPIC_MAP, reputation_scores_path:)

  def write_scores!(*rows)
    file = Tempfile.new(["reputation_scores", ".jsonl"])
    rows.each { |row| file.puts(row.to_json) }
    file.close
    file
  end
end
