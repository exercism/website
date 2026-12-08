# Imports every Discourse topic, in batches in id order, and then how far
# each person has read each topic, and the topics they watched or muted (see
# ImportTopicUsers), the categories they watched (ImportCategoryUsers) and
# their unfinished drafts (ImportDrafts). It counts the tag watches and mutes,
# which our forum has no place for (CountTagUsers). It can run again at any time: a thread that is up to
# date with its topic is skipped, so a run that stops part way picks up where
# it stopped, and a later run imports only what changed on Discourse since.
# `force` imports every topic again, which is what to do after changing a
# setting in Forum::DiscourseImport.
#
# Before it starts, it checks that every Discourse category has a place in
# Forum::DiscourseImport::CATEGORIES. A topic that fails is reported and left
# for the next run, and the others carry on.
class Forum::DiscourseImport::Run
  include Mandate

  initialize_with :source, :uploads_directory, force: false, output: nil

  def call
    check_categories!

    last_id = 0
    loop do
      ids = source.topic_ids_after(last_id, Forum::DiscourseImport::BATCH_SIZE, private_messages:)
      break if ids.empty?

      import_batch(ids)
      last_id = ids.last
      # New threads must not take the ids of imported topics.
      Forum::Thread.connection.reset_pk_sequence!(Forum::Thread.table_name)
      log "Topics up to #{last_id}: #{summary}"
    end

    recount_categories!
    topic_users = Forum::DiscourseImport::ImportTopicUsers.(source, users, output:)
    category_users = Forum::DiscourseImport::ImportCategoryUsers.(source, users, categories, output:)
    drafts = Forum::DiscourseImport::ImportDrafts.(source, users, uploads, categories, output:)
    stats.merge(topic_users, category_users, drafts, tag_users: Forum::DiscourseImport::CountTagUsers.(source),
      uploads_imported: uploads.imported_count, uploads_left_out: uploads.left_out)
  end

  private
  def check_categories!
    unmapped = categories.values.pluck(:path).select { |path| Forum::DiscourseImport.destination_path(path) == :unmapped }
    missing = Forum::DiscourseImport::CATEGORIES.values.compact.uniq.
      push(Forum::DiscourseImport::TRACK_CATEGORY_DESTINATION, Forum::DiscourseImport::PRIVATE_MESSAGES_CATEGORY).compact.
      reject { |path| Forum::Category.from_path(path) }
    return if unmapped.empty? && missing.empty?

    raise Forum::DiscourseImport::UnmappedCategoriesError,
      "Discourse categories with no place: #{unmapped.sort.join(', ').presence || 'none'}. " \
      "Our categories that don't exist: #{missing.sort.join(', ').presence || 'none'}."
  end

  def import_batch(ids)
    topics = source.topics(ids)
    answers = source.answers(ids)
    topics.each { |topic| topic[:changed_at] = [topic[:changed_at], answers.dig(topic[:id], :updated_at)].compact.max }
    imported_at = Forum::Thread.where(id: ids, discourse_id: ids).pluck(:id, :discourse_updated_at).to_h
    topics = topics.reject { |topic| up_to_date?(topic, imported_at[topic[:id]]) }
    return if topics.empty?

    topic_ids = topics.pluck(:id)
    posts = source.posts(topic_ids)
    post_ids = posts.pluck(:id)
    revisions = source.revisions(post_ids).group_by { |row| row[:post_id] }
    likes = source.likes(post_ids).group_by { |row| row[:post_id] }
    polls = source.polls(post_ids)
    tags = source.tag_names(topic_ids)
    users.load(topics.pluck(:user_id) + posts.pluck(:user_id) + revisions.values.flatten.pluck(:user_id) +
      likes.values.flatten.pluck(:user_id))

    posts_by_topic = posts.group_by { |post| post[:topic_id] }
    topics.each do |topic|
      import_topic(topic, posts_by_topic.fetch(topic[:id], []), revisions, likes, polls, answers[topic[:id]],
        tags.fetch(topic[:id], []))
    end
  end

  def import_topic(topic, posts, revisions, likes, polls, answer, tags)
    destination = Forum::DiscourseImport::MapCategory.(
      categories.dig(topic[:category_id], :path).to_s, tags,
      private_message: topic[:archetype] == "private_message"
    )
    return count(:left_out) if destination.nil?

    thread = Forum::DiscourseImport::ImportTopic.(topic, posts, revisions, likes, answer, destination, users, uploads, polls:)
    count(thread ? :imported : :left_out)
  rescue StandardError => e
    # The topic's transaction rolled back the uploads it copied, so the
    # URLs that were remembered for them no longer lead anywhere.
    uploads.forget!
    count(:failed)
    failures << { topic_id: topic[:id], error: "#{e.class}: #{e.message}" }
    log "Topic #{topic[:id]} failed: #{e.class}: #{e.message}"
  end

  def up_to_date?(topic, imported_at)
    return false if force || imported_at.nil? || topic[:changed_at].nil?
    return false if imported_at < topic[:changed_at]

    count(:unchanged)
    true
  end

  # Each category counts its threads that aren't deleted, as
  # Forum::Thread::Delete keeps them.
  def recount_categories!
    Forum::Category.connection.execute(<<~SQL)
      UPDATE forum_categories SET threads_count = (
        SELECT COUNT(*) FROM forum_threads
        WHERE forum_threads.category_id = forum_categories.id AND forum_threads.deleted_at IS NULL
      )
    SQL
  end

  def private_messages = Forum::DiscourseImport::PRIVATE_MESSAGES_CATEGORY.present?

  memoize
  def categories = source.categories.index_by { |category| category[:id] }

  memoize
  def users = Forum::DiscourseImport::UserMap.new(source)

  memoize
  def uploads = Forum::DiscourseImport::Uploads.new(source, uploads_directory, users)

  memoize
  def stats = { imported: 0, unchanged: 0, left_out: 0, failed: 0, failures: [] }

  def failures = stats[:failures]

  def count(key) = stats[key] += 1

  def summary = stats.except(:failures).map { |key, value| "#{value} #{key.to_s.humanize(capitalize: false)}" }.join(", ")

  def log(message) = output&.puts(message)
end
