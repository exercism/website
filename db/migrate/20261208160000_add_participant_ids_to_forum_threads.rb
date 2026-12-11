class AddParticipantIdsToForumThreads < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    # The people in the list's People column (see Forum::Thread::UpdatePosters),
    # so the list doesn't count each thread's posters.
    add_column :forum_threads, :participant_ids, :bigint, array: true, null: false, default: []
  end
end
