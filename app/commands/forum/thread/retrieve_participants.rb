class Forum::Thread::RetrieveParticipants
  include Mandate

  initialize_with :threads

  def call
    preload_starters_and_last_posters!
    users.index_by(&:id)
  end

  private
  def preload_starters_and_last_posters!
    ActiveRecord::Associations::Preloader.new(
      records: threads.to_a, associations: %i[user last_post_user], available_records: users
    ).()
  end

  memoize
  def users = User.includes(:profile).where(id: ids).to_a

  def ids = threads.flat_map { |thread| [thread.user_id, thread.last_post_user_id, *thread.participant_ids] }.compact.uniq
end
