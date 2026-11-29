class Forum::Post::Like
  include Mandate

  initialize_with :post, :user

  def call
    ActiveRecord::Base.transaction do
      like = Forum::Like.create_or_find_by!(post:, user:)
      increment! if like.previously_new_record?
    end
    post.reload
  end

  private
  def increment!
    Forum::Post.where(id: post.id).update_all("likes_count = likes_count + 1")
    Forum::Thread.where(id: post.thread_id).update_all("likes_count = likes_count + 1")
  end
end
