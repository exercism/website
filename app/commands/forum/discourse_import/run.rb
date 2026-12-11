# Imports every Discourse topic, in batches in id order, and then how far
# each person has read each topic, and the topics they watched or muted (see
# ImportTopicUsers), the categories they watched (ImportCategoryUsers) and
# their unfinished drafts (ImportDrafts) and their unread notifications
# (ImportNotifications), which send no emails. It gives the people who helped in
# each topic their reputation, from the scores file (ImportReputation). It
# counts the tag watches and mutes, which our forum has no place for
# (CountTagUsers), and the uploads that aren't images, which the old forum
# only allowed (see Forum::DiscourseImport::IMAGE_TYPES).
#
# The import runs before the forum opens, and its code goes after that. It
# refuses to run once anyone has written a thread or a post here, because it
# would write over what happened here. Until then it can run again: a thread
# that is up to date with its topic is skipped, so a run that stops part way
# picks up where it stopped, and a later run imports only what changed on
# Discourse since. `force` imports every topic again, which is what to do
# after changing a setting in Forum::DiscourseImport. At the end of a run, it
# removes each thread imported before whose topic it didn't import this time
# (Discourse deleted it, unlisted it, made it a private message or moved it
# to a category that stays out).
#
# Each topic goes where the topic map says, or where its Discourse category
# goes (see MapCategory). Before it starts, it checks that every Discourse
# category has a place in Forum::DiscourseImport::CATEGORIES, that every
# category key in the settings and the map is one of ours, and that no
# category only some people could read on Discourse goes into a category
# everyone sees. A topic that fails is reported and left for the next run,
# and the others carry on.
class Forum::DiscourseImport::Run
  include Mandate

  initialize_with :source, :uploads_directory, force: false, output: nil,
    topic_map_path: Forum::DiscourseImport::TOPIC_MAP_PATH, reputation_scores_path: nil

  def call
    check_forum_not_in_use!
    check_categories!
    check_notifications!
    read_reputation_scores!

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
    remove_threads_not_imported!

    reputation = Forum::DiscourseImport::ImportReputation.(source, users, reputation_scores, output:)
    topic_users = Forum::DiscourseImport::ImportTopicUsers.(source, users, output:)
    category_users = Forum::DiscourseImport::ImportCategoryUsers.(source, users, categories, output:)
    drafts = Forum::DiscourseImport::ImportDrafts.(source, users, uploads, categories, output:)
    # After the watches and mutes, so that a muted thread brings no notifications.
    notifications = Forum::DiscourseImport::ImportNotifications.(source, users, output:)
    stats.merge(reputation, topic_users, category_users, drafts, notifications, tag_users: Forum::DiscourseImport::CountTagUsers.(source),
      uploads_imported: uploads.imported_count, uploads_left_out: uploads.left_out,
      non_image_uploads: source.non_image_upload_counts(Forum::DiscourseImport::IMAGE_TYPES.keys))
  end

  private
  def check_forum_not_in_use!
    return unless Forum::Thread.where(discourse_id: nil).exists? || Forum::Post.where(discourse_id: nil).exists?

    raise Forum::DiscourseImport::ForumInUseError,
      "Threads or posts have been written on this forum, so the import can't run any more."
  end

  def check_categories!
    unmapped = categories.values.pluck(:path).select { |path| Forum::DiscourseImport.destination_key(path) == :unmapped }
    missing = [
      *Forum::DiscourseImport::CATEGORIES.values, *topic_map.category_keys,
      Forum::DiscourseImport::TRACK_CATEGORY_DESTINATION, Forum::DiscourseImport::PRIVATE_MESSAGES_CATEGORY
    ].compact.uniq.reject { |key| Forum::Category.find_by(key:) }
    made_public = categories.values.select { |category| category[:read_restricted] && public_destination?(category[:path]) }.
      pluck(:path)
    return if unmapped.empty? && missing.empty? && made_public.empty?

    raise Forum::DiscourseImport::UnmappedCategoriesError,
      "Discourse categories with no place: #{unmapped.sort.join(', ').presence || 'none'}. " \
      "Our categories that don't exist: #{missing.sort.join(', ').presence || 'none'}. " \
      "Restricted Discourse categories that would go into a category everyone sees: " \
      "#{made_public.sort.join(', ').presence || 'none'}."
  end

  # The notifications are read at the end, so a copy of the database without
  # them stops the import before it starts.
  def check_notifications!
    return if source.notifications?

    raise Forum::DiscourseImport::MissingNotificationsError,
      "The copy of Discourse's database has no notifications table, so people's unread notifications can't come across."
  end

  def public_destination?(path)
    key = Forum::DiscourseImport.destination_key(path)
    return false if key.nil? || key == :unmapped

    # Signed-out visitors see what everyone sees.
    !!Forum::Category.find_by(key:)&.visible_to?(nil)
  end

  # A mistake in the scores file stops the import before it starts.
  def read_reputation_scores! = reputation_scores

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
    revisions = edit_history_public? ? source.revisions(post_ids).group_by { |row| row[:post_id] } : {}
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
    return count(:left_out) if Forum::DiscourseImport.left_out_topic?(topic)

    destination = Forum::DiscourseImport::MapCategory.(
      categories.dig(topic[:category_id], :path).to_s, tags,
      topic_map_entry: topic_map[topic[:id]], private_message: topic[:archetype] == "private_message"
    )
    return count(:left_out) if destination.nil?

    destination.slugs_not_found.each { |slug| stats[:topic_map_slugs_not_found][slug] += 1 }

    thread = Forum::DiscourseImport::ImportTopic.(topic, posts, revisions, likes, answer, destination, users, uploads, polls:)
    return count(:left_out) unless thread

    kept_topic_ids << topic[:id]
    count(:imported)
  rescue StandardError => e
    # The topic's transaction rolled back the uploads it copied, so the
    # URLs that were remembered for them no longer lead anywhere.
    uploads.forget!
    # A thread imported before stays until a run imports its topic.
    kept_topic_ids << topic[:id]
    count(:failed)
    failures << { topic_id: topic[:id], error: "#{e.class}: #{e.message}" }
    log "Topic #{topic[:id]} failed: #{e.class}: #{e.message}"
  end

  def up_to_date?(topic, imported_at)
    return false if force || imported_at.nil? || topic[:changed_at].nil?
    return false if imported_at < topic[:changed_at]

    kept_topic_ids << topic[:id]
    count(:unchanged)
    true
  end

  def remove_threads_not_imported!
    gone = Forum::Thread.where.not(discourse_id: nil).pluck(:id).reject { |id| kept_topic_ids.include?(id) }
    Forum::Thread.where(id: gone).find_each do |thread|
      Forum::Thread::Delete.(thread)
      count(:removed)
    end
  end

  memoize
  def kept_topic_ids = Set.new

  memoize
  def edit_history_public? = source.edit_history_public?

  def private_messages = Forum::DiscourseImport::PRIVATE_MESSAGES_CATEGORY.present?

  memoize
  def categories = source.categories.index_by { |category| category[:id] }

  memoize
  def topic_map = Forum::DiscourseImport::TopicMap.new(topic_map_path)

  memoize
  def reputation_scores = Forum::DiscourseImport::ReputationScores.new(reputation_scores_path)

  memoize
  def users = Forum::DiscourseImport::UserMap.new(source)

  memoize
  def uploads = Forum::DiscourseImport::Uploads.new(source, uploads_directory, users)

  memoize
  def stats
    { imported: 0, unchanged: 0, left_out: 0, removed: 0, failed: 0, failures: [], topic_map_slugs_not_found: Hash.new(0) }
  end

  def failures = stats[:failures]

  def count(key) = stats[key] += 1

  def summary
    stats.slice(:imported, :unchanged, :left_out, :failed).
      map { |key, value| "#{value} #{key.to_s.humanize(capitalize: false)}" }.join(", ")
  end

  def log(message) = output&.puts(message)
end
