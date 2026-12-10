# Imports Discourse's user-to-user private messages. It leaves out the topics
# with Discourse's tutorial bot in them, and the topics with someone whose
# Exercism account doesn't exist (any more), following the rule that a
# deleted account's conversations are deleted. The topics between the same
# set of people become one conversation. A topic with only one person in it
# (such as one between two Discourse accounts of the same Exercism user) is
# left out.
#
# It runs once, before messages open, and its code goes after that. It
# refuses to run if anyone has written a message here, because the imported
# messages would count as read and sort after the newer ones. Until then it
# can run again: messages imported before are skipped, so a run that stops
# part way picks up where it stopped. A conversation that fails is reported,
# and the others carry on. It returns the counts for the report.
class Conversation::DiscourseImport::Run
  include Mandate

  initialize_with :source, :uploads_directory, output: nil

  def call
    check_no_messages_written_here!
    users.load(topics.flat_map { |topic| topic[:user_ids] })
    groups.each { |user_ids, group| import_group(user_ids, group) }
    stats.merge(uploads_imported: uploads.imported_count, uploads_left_out: uploads.left_out)
  end

  private
  def check_no_messages_written_here!
    return unless Conversation::Message.where(discourse_post_id: nil).exists?

    raise Conversation::DiscourseImport::MessagesInUseError,
      "Messages have been written here, so the import can't run any more."
  end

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
    importable = topics.reject { |topic| topic[:with_discobot] || missing_account?(topic) || one_person?(topic) }
    importable.group_by { |topic| exercism_ids(topic) }
  end

  def missing_account?(topic) = topic[:user_ids].any? { |id| users[id].nil? }
  def one_person?(topic) = exercism_ids(topic).size < 2

  # Someone with two Discourse accounts is one person here.
  def exercism_ids(topic) = topic[:user_ids].map { |id| users[id] }.compact.uniq.sort

  memoize
  def topics = source.private_message_topics

  memoize
  def stats
    with_discobot = topics.select { |topic| topic[:with_discobot] }
    left_out = topics.reject { |topic| topic[:with_discobot] }.select { |topic| missing_account?(topic) }
    one_person = topics.reject { |topic| topic[:with_discobot] || missing_account?(topic) }.select { |topic| one_person?(topic) }

    Hash.new(0).merge(
      topics: topics.size,
      sets_of_people: topics.map { |topic| topic[:user_ids] }.uniq.size,
      topics_with_discobot: with_discobot.size,
      sets_with_discobot: with_discobot.map { |topic| topic[:user_ids] }.uniq.size,
      topics_with_deleted_accounts: left_out.size,
      topics_with_one_person: one_person.size,
      topics_sent_to_groups: topics.count { |topic| topic[:sent_to_group] },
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
