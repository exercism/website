require "test_helper"

# Runs a user with every kind of forum data through both account commands,
# because foreign keys to users would stop either one if any of it were missed.
class Forum::ResetUserTest < ActiveSupport::TestCase
  test "resetting an account moves the user's threads and posts to the ghost user and deletes the rest" do
    build_forum!

    User::ResetAccount.(@user)
    perform_enqueued_jobs

    assert_forum_reset!
  end

  test "deleting an account moves the user's threads and posts to the ghost user and deletes the rest" do
    build_forum!

    User::DestroyAccount.(@user)
    perform_enqueued_jobs(only: ->(job) { job["arguments"].first == Forum::Thread::UpdatePosters.name })

    refute User.exists?(@user.id)
    assert_forum_reset!
  end

  test "keeps a thread's likes_count at zero or more" do
    create :user, :ghost
    user = create :user
    post = create :forum_post
    Forum::Like.create!(post:, user:)

    Forum::ResetUser.(user)

    assert_equal 0, post.reload.likes_count
    assert_equal 0, post.thread.reload.likes_count
  end

  test "deletes the posts of a user in purgatory or disabled, because the ghost user's posts show to everyone" do
    create :user, :ghost
    category = Forum::Category.find(:off_topic)

    %i[purgatory disabled].each do |status|
      user = create :user
      other = create :user
      lone_thread = Forum::Thread::Create.(user, category, "Nobody replied", "Opening post")
      answered_thread = Forum::Thread::Create.(user, category, "Someone replied", "Opening post")
      Forum::Post::Create.(answered_thread, other, "A reply")
      Forum::Post::Create.(answered_thread, user, "The user's reply")
      others_thread = Forum::Thread::Create.(other, category, "Someone else's thread", "Their opening post")
      reply_in_others_thread = Forum::Post::Create.(others_thread, user, "The user's reply")
      Forum::Post.where(user_id: [user.id, other.id]).update_all(moderation_status: Forum::Post.moderation_statuses[:skipped])
      user.update_column(:moderation_status, User.moderation_statuses[status])

      Forum::ResetUser.(user.reload)

      refute Forum::Thread.exists?(lone_thread.id), status
      refute Forum::Post.exists?(reply_in_others_thread.id), status
      assert Forum::Post.find_by(thread: answered_thread, number: 1).deleted?, status
      assert_equal [other.id], answered_thread.posts.where(number: 2..).pluck(:user_id), status
      assert_empty Forum::Post.shown_to_others.where(user_id: User::GHOST_USER_ID), status
    end
  end

  private
  def build_forum!
    @ghost = create :user, :ghost
    @user = create :user
    @other = create :user
    category = Forum::Category.find(:off_topic)

    # The user starts a thread, someone replies, and the user posts last.
    @own_thread = Forum::Thread::Create.(@user, category, "The user's own thread", "Opening post")
    @own_first_post = @own_thread.first_post
    @others_reply = Forum::Post::Create.(@own_thread, @other, "A reply")
    @own_reply = Forum::Post::Create.(@own_thread, @user, "The user's reply")
    Forum::Post::Update.(@own_first_post, @user, "Opening post, edited")

    # The user replies in someone else's thread, and someone else posts last.
    @others_thread = Forum::Thread::Create.(@other, category, "Someone else's thread", "Their opening post")
    @others_first_post = @others_thread.first_post
    @reply_in_others_thread = Forum::Post::Create.(@others_thread, @user, "The user's reply")
    Forum::Post::Create.(@others_thread, @other, "The last post")
    # Jev has checked the posts, so the People columns name their authors.
    Forum::Post.find_each { |post| Moderation::UpdateContentStatus.(post, :checked) }

    # Likes by the user, and one by someone else.
    Forum::Post::Like.(@others_reply, @user)
    Forum::Post::Like.(@others_first_post, @user)
    Forum::Post::Like.(@own_first_post, @other)

    Forum::Thread::MarkResolution.(@others_thread, @reply_in_others_thread, @user)

    Forum::Thread::Watch.(@others_thread, @user)
    Forum::Category::Watch.(category, @user)
    Forum::Category::Watch.(category, @other)
    @draft = create :forum_draft, user: @user
    @upload = UploadedImage::Create.(@user, image_file)
    @blob = @upload.file.blob

    # An upload shown by one of the user's posts, and one shown only by their draft.
    @shown_upload = UploadedImage::Create.(@user, image_file)
    UploadedImage::Reference.create!(uploaded_image: @shown_upload, referencer: @own_reply)
    @drafted_upload = UploadedImage::Create.(@user, image_file)
    UploadedImage::Reference.create!(uploaded_image: @drafted_upload, referencer: @draft)
  end

  def assert_forum_reset!
    @own_thread.reload
    assert_equal @ghost.id, @own_thread.user_id
    assert_equal @ghost.id, @own_thread.last_post_user_id
    # The replies count once Jev has checked them, which one test runs and the other doesn't.
    assert_equal Forum::Post.listed_for(nil).where(thread_id: @own_thread.id).count, @own_thread.posts_count
    assert_equal 1, @own_thread.likes_count
    assert_equal [@ghost.id, @other.id, @ghost.id], @own_thread.posts.pluck(:user_id)
    assert_equal [@ghost.id], @own_first_post.reload.revisions.pluck(:user_id)
    assert_equal 1, @own_first_post.likes_count
    assert_equal 0, @others_reply.reload.likes_count

    @others_thread.reload
    assert_equal @other.id, @others_thread.user_id
    assert_equal @other.id, @others_thread.last_post_user_id
    assert_equal 0, @others_thread.likes_count
    assert_equal @ghost.id, @reply_in_others_thread.reload.user_id
    assert_equal @ghost.id, @others_thread.resolution_marked_by_id
    assert_equal [@other.id, @ghost.id], @others_thread.participant_ids
    assert_equal [@ghost.id, @other.id], @own_thread.participant_ids
    assert_equal 0, @others_first_post.reload.likes_count

    refute Forum::Like.where(user_id: @user.id).exists?
    assert_equal 1, Forum::Like.count
    refute Forum::ThreadReading.where(user_id: @user.id).exists?
    assert Forum::ThreadReading.where(user_id: @other.id).exists?
    refute Forum::ThreadWatch.where(user_id: @user.id).exists?
    assert_equal 1, @own_thread.watchers_count
    assert_equal 1, @others_thread.watchers_count
    assert_equal [@other.id], Forum::CategoryWatch.pluck(:user_id)
    refute Forum::Draft.where(user_id: @user.id).exists?
    refute UploadedImage::Reference.where(referencer: @draft).exists?

    assert_equal @ghost.id, @shown_upload.reload.user_id
    assert_equal [@shown_upload.id], UploadedImage.where(user_id: @ghost.id).pluck(:id)
    refute UploadedImage.exists?(@upload.id)
    refute UploadedImage.exists?(@drafted_upload.id)
    perform_enqueued_jobs(only: ActiveStorage::PurgeJob)
    refute ActiveStorage::Blob.exists?(@blob.id)
    refute ActiveStorage::Blob.exists?(@drafted_upload.file.blob.id)
    assert ActiveStorage::Blob.exists?(@shown_upload.file.blob.id)
  end

  def image_file
    Rack::Test::UploadedFile.new(Rails.root.join("app", "images", "favicon.png"), "image/png", original_filename: "screenshot.png")
  end
end
