class Forum::Thread::CountPostsEveryoneSees
  include Mandate

  initialize_with :thread

  def call
    count, last = Forum::Post.listed_for(nil).where(thread_id: thread.id).
      pick(Arel.sql("COUNT(*)"), Arel.sql("COALESCE(MAX(forum_posts.number), 0)"))

    { posts_count: count, last_visible_post_number: last }
  end
end
