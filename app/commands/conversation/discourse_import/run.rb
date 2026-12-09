# Imports Discourse's user-to-user private messages. It leaves out the topics
# with Discourse's tutorial bot in them, and the topics with someone whose
# Exercism account doesn't exist (any more), following the rule that a
# deleted account's conversations are deleted. The topics between the same
# set of people become one conversation.
#
# It can run again at any time. Messages imported before are skipped, so a
# run that stops part way picks up where it stopped. A conversation that
# fails is reported, and the others carry on. It returns the counts for the
# report.
class Conversation::DiscourseImport::Run
  include Mandate

  initialize_with :source, :uploads_directory, output: nil

  def call
    users.load(topics.flat_map { |topic| topic[:user_ids] })
    groups.each { |user_ids, group| import_group(user_ids, group) }
    stats.merge(uploads_imported: uploads.imported_count, uploads_left_out: uploads.left_out)
  end

  private
  def import_group(user_ids, group)
    posts = source.posts(group.pluck(:id))
    users.load(posts.pluck(:user_id))
    result = Conversation::DiscourseImport::ImportConversation.(user_ids, posts, users, uploads)
    stats[result[:created] ? :conversations_created : :conversations_updated] += 1
    stats[:messages_imported] += result[:imported]
    stats[:messages_skipped] += result[:skipped]
  rescue StandardError => e
    stats[:failures] << { topic_ids: group.pluck(:id), error: "#{e.class}: #{e.message}" }
    log "Failed topics #{group.pluck(:id).join(', ')}: #{e.message}"
  end

  # The topics to import, grouped by their people's Exercism user ids.
  memoize
  def groups
    importable = topics.reject { |topic| topic[:with_discobot] || missing_account?(topic) }
    importable.group_by { |topic| exercism_ids(topic).sort }
  end

  def missing_account?(topic) = exercism_ids(topic).any?(&:nil?)
  def exercism_ids(topic) = topic[:user_ids].map { |id| users[id] }

  memoize
  def topics = source.private_message_topics

  memoize
  def stats
    with_discobot = topics.select { |topic| topic[:with_discobot] }
    left_out = topics.reject { |topic| topic[:with_discobot] }.select { |topic| missing_account?(topic) }

    Hash.new(0).merge(
      topics: topics.size,
      sets_of_people: topics.map { |topic| topic[:user_ids] }.uniq.size,
      topics_with_discobot: with_discobot.size,
      sets_with_discobot: with_discobot.map { |topic| topic[:user_ids] }.uniq.size,
      topics_with_deleted_accounts: left_out.size,
      conversations: groups.size,
      conversations_created: 0,
      conversations_updated: 0,
      messages_imported: 0,
      messages_skipped: 0,
      failures: []
    )
  end

  memoize
  def users = Conversation::DiscourseImport::UserMap.new(source)

  memoize
  def uploads = Conversation::DiscourseImport::Uploads.new(source, uploads_directory)

  def log(message) = output&.puts(message)
end
