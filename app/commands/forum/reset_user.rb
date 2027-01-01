class Forum::ResetUser
  include Mandate

  initialize_with :user

  def call
    delete_held_posts!
    remove_likes!
    involved_threads = Forum::Thread.started_or_replied_to_by(user).ids
    move_content_to_ghost!
    update_visibility!(involved_threads)
    update_participants!
    delete_personal_records!
  end

  private
  # Delete the replies first and look each post up again, because deleting a post can delete its thread.
  def delete_held_posts!
    return unless user.in_purgatory? || user.disabled?

    Forum::Post.where(user_id: user.id).order(number: :desc).pluck(:id).each do |id|
      post = Forum::Post.find_by(id:)
      Forum::Post::Delete.(post) if post && !post.deleted?
    end
  end

  def remove_likes!
    ActiveRecord::Base.transaction do
      liked_posts = Forum::Post.where(id: likes.select(:post_id))
      liked_posts.group(:thread_id).count.each do |thread_id, count|
        Forum::Thread.where(id: thread_id).update_all(["likes_count = GREATEST(likes_count - ?, 0)", count])
      end
      liked_posts.where("likes_count > 0").update_all("likes_count = likes_count - 1")
      likes.delete_all
    end
  end

  def move_content_to_ghost!
    Forum::Thread.where(user_id: user.id).update_all(user_id: User::GHOST_USER_ID)
    Forum::Thread.where(last_post_user_id: user.id).update_all(last_post_user_id: User::GHOST_USER_ID)
    Forum::Thread.where(resolution_marked_by_id: user.id).update_all(resolution_marked_by_id: User::GHOST_USER_ID)
    Forum::Post.where(user_id: user.id).update_all(user_id: User::GHOST_USER_ID)
    Forum::PostRevision.where(user_id: user.id).update_all(user_id: User::GHOST_USER_ID)
  end

  def update_visibility!(thread_ids)
    Forum::Thread::UpdateVisibilities.(Forum::Thread.where(id: thread_ids))
  end

  def update_participants!
    Forum::Thread.where("? = ANY(participant_ids)", user.id).find_each(&:update_posters_later)
  end

  def delete_personal_records!
    Forum::ThreadReading.where(user_id: user.id).delete_all
    watched_thread_ids = Forum::ThreadWatch.where(user_id: user.id).pluck(:thread_id)
    Forum::ThreadWatch.where(user_id: user.id).delete_all
    Forum::Thread::UpdateWatchersCount.(watched_thread_ids)
    Forum::CategoryWatch.where(user_id: user.id).delete_all
    # Destroy each draft, so its uploaded image references are destroyed too.
    Forum::Draft.where(user_id: user.id).destroy_all
  end

  def likes = Forum::Like.where(user_id: user.id)
end
