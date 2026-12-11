# Gives the people who helped in the old Discourse topics their forum help
# reputation, from the scores worked out outside the website (see
# Forum::DiscourseImport::ReputationScores). Each token belongs to the
# imported thread, so it links to the thread's page here, and it was earned
# on the day of the thread's last post.
#
# Nobody is told: the tokens arrive already seen, and a Contributor badge they
# earn is awarded without a notification or an email.
#
# It can run again at any time: someone already holding a token for a thread
# keeps it as it is. A person whose Discourse username isn't found, or who
# became the ghost or system user, gets nothing and is counted in the report.
class Forum::DiscourseImport::ImportReputation
  include Mandate

  initialize_with :source, :users, :scores, output: nil

  def call
    scores.topic_ids.each_slice(Forum::DiscourseImport::BATCH_SIZE) do |topic_ids|
      import_batch(topic_ids)
      log "Reputation for #{stats[:reputation_topics]} topics: #{stats[:reputation_tokens_created]} tokens"
    end
    stats
  end

  private
  def import_batch(topic_ids)
    threads = Forum::Thread.where(discourse_id: topic_ids).index_by(&:discourse_id)
    discourse_user_ids = source.user_ids_by_username(scores.usernames(topic_ids))
    users.load(discourse_user_ids.values)
    exercism_users = User.where(id: discourse_user_ids.values.map { |id| users[id] }).index_by(&:id)

    topic_ids.each do |topic_id|
      thread = threads[topic_id]
      next count(:reputation_topics_not_imported) if thread.nil?

      count(:reputation_topics)
      scores[topic_id].each do |username, level|
        discourse_user_id = discourse_user_ids[username.downcase]
        award!(thread, discourse_user_id && exercism_users[users[discourse_user_id]], level)
      end
    end
  end

  def award!(thread, user, level)
    return count(:reputation_people_not_found) if user.nil? || user.ghost? || user.system?

    token = User::ReputationToken::Create.(user, :forum_help, thread:, level:, earned_on: thread.last_posted_at.to_date,
      notify: false)
    count(token.previously_new_record? ? :reputation_tokens_created : :reputation_tokens_existing)
  end

  def count(key) = stats[key] += 1

  memoize
  def stats
    {
      reputation_topics: 0, reputation_topics_not_imported: 0, reputation_tokens_created: 0,
      reputation_tokens_existing: 0, reputation_people_not_found: 0
    }
  end

  def log(message) = output&.puts(message)
end
