class Forum::Thread::UpdatePosters
  include Mandate

  queue_as :background

  MAX_PARTICIPANTS = 5

  initialize_with :thread

  def call
    Forum::Thread::UpdateLastPost.(thread)
    thread.update_columns(participant_ids:)
    Forum::Thread::NotifyReaders.(thread)
  end

  private
  # Use only the posts everyone sees, because every reader sees the same column and it mustn't reveal a reply waiting for Jev.
  memoize
  def posts_shown_to_others = thread.posts.shown_to_others

  def participant_ids
    starter = posts_shown_to_others.where(number: 1).pick(:user_id)
    last = posts_shown_to_others.reorder(number: :desc).pick(:user_id)
    room = MAX_PARTICIPANTS - [starter, last].compact.uniq.size
    [starter, *frequent_poster_ids.excluding(starter, last).first(room), last].compact.uniq
  end

  def frequent_poster_ids
    posts_shown_to_others.reorder(nil).group(:user_id).
      order(Arel.sql("COUNT(*) DESC, MIN(forum_posts.number) ASC")).
      pluck(:user_id)
  end
end
