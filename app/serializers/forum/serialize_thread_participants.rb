# The first few people to post in a thread, in the order they first posted,
# for the avatars on the thread page. Deleted posts don't count.
class Forum::SerializeThreadParticipants
  include Mandate

  initialize_with :thread, limit: 6

  def call
    users = User.where(id: user_ids).includes(:profile).index_by(&:id)
    user_ids.filter_map { |id| users[id] }.map { |user| Forum::SerializeAuthor.(user) }
  end

  private
  memoize
  def user_ids
    Forum::Post.not_deleted.where(thread_id: thread.id).
      group(:user_id).order(Arel.sql("MIN(number)")).limit(limit).pluck(:user_id)
  end
end
