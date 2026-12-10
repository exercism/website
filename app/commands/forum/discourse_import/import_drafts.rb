# Brings across the posts people had started on Discourse and not finished,
# from its drafts, so that their composers open with the text they left.
#
# - A new topic draft becomes the user's new thread draft, with its title, and
#   the category, track and exercise its category and tags give (see
#   MapCategory). Discourse lets someone keep several new topic drafts, and
#   our forum keeps one, so the newest one wins. A draft for a category that
#   isn't imported keeps its text and has no category.
# - A reply draft becomes the user's draft for that thread. Drafts for topics
#   that weren't imported, or were deleted, stay out.
# - Drafts of edits and of private messages stay out, because our edits have
#   no drafts and private messages aren't imported.
#
# The text is converted as posts are (see ConvertMarkdown). It can run again
# at any time. A draft changes only if Discourse's draft is newer than ours,
# so a draft someone carried on writing here is kept. A draft someone
# published or deleted here comes back if the import runs again.
class Forum::DiscourseImport::ImportDrafts
  include Mandate

  initialize_with :source, :users, :uploads, :categories, output: nil

  def call
    last_id = 0
    loop do
      rows = source.drafts_after(last_id, Forum::DiscourseImport::DRAFTS_BATCH_SIZE)
      break if rows.empty?

      users.load(rows.pluck(:user_id))
      newest_only(rows).each { |row| import(row) }
      last_id = rows.last[:id]
      log "Drafts up to #{last_id}: #{stats[:drafts_imported]} imported"
    end
    stats
  end

  private
  # Leaves out all but each user's newest new topic draft in the batch. A
  # newer one in a later batch replaces it when it is saved.
  def newest_only(rows)
    new_topics, others = rows.partition { |row| Forum::DiscourseImport::NEW_TOPIC_DRAFT_KEY.match?(row[:draft_key]) }
    newest = new_topics.group_by { |row| row[:user_id] }.values.map { |same| same.max_by { |row| row[:updated_at] } }
    stats[:drafts_left_out] += new_topics.size - newest.size
    others + newest
  end

  def import(row)
    data = parse(row[:data])
    user_id = users[row[:user_id]]
    attributes = draft_attributes(row[:draft_key], data) unless SKIPPED_USER_IDS.include?(user_id)
    return count(:drafts_left_out) if attributes.nil? || attributes.values_at(:title, :content_markdown).all?(&:blank?)

    save(user_id, row, attributes)
  end

  def draft_attributes(key, data)
    if Forum::DiscourseImport::NEW_TOPIC_DRAFT_KEY.match?(key)
      new_thread_attributes(data) if NEW_TOPIC_ACTIONS.include?(data["action"])
    elsif (topic_id = key[Forum::DiscourseImport::REPLY_DRAFT_KEY, 1])
      reply_attributes(topic_id.to_i, data) if REPLY_ACTIONS.include?(data["action"])
    end
  end

  def new_thread_attributes(data)
    destination = destination(data["categoryId"], Array(data["tags"]).map(&:to_s))
    {
      key: Forum::Draft::NEW_THREAD_KEY,
      title: data["title"].to_s.first(255).presence,
      category: destination&.category&.key,
      track_slug: destination&.track&.slug,
      exercise_slug: destination&.exercise&.slug,
      content_markdown: markdown(data["reply"])
    }
  end

  def reply_attributes(topic_id, data)
    thread = Forum::Thread.find_by(id: topic_id, discourse_id: topic_id)
    return if thread.nil?

    { key: Forum::Draft.reply_key(thread), content_markdown: markdown(data["reply"]) }
  end

  def destination(discourse_category_id, tags)
    path = categories.dig(discourse_category_id, :path)
    path && Forum::DiscourseImport::MapCategory.(path, tags)
  end

  def markdown(raw)
    Forum::DiscourseImport::ConvertMarkdown.(raw.to_s, uploads, users:).first(Forum::Draft::MAX_CONTENT_LENGTH).presence
  end

  def save(user_id, row, attributes)
    draft = Forum::Draft.find_or_initialize_by(user_id:, key: attributes.delete(:key))
    return count(:drafts_left_out) if draft.persisted? && draft.updated_at >= row[:updated_at]

    draft.assign_attributes(**attributes, created_at: draft.created_at || row[:created_at], updated_at: row[:updated_at])
    draft.save!
    count(:drafts_imported)
  end

  def parse(json)
    data = JSON.parse(json.to_s)
    data.is_a?(Hash) ? data : {}
  rescue JSON::ParserError
    {}
  end

  def count(key) = stats[key] += 1

  memoize
  def stats = { drafts_imported: 0, drafts_left_out: 0 }

  def log(message) = output&.puts(message)

  # Discourse's composer actions. Older drafts may have none.
  NEW_TOPIC_ACTIONS = [nil, "createTopic"].freeze
  REPLY_ACTIONS = [nil, "reply"].freeze
  SKIPPED_USER_IDS = [User::GHOST_USER_ID, User::SYSTEM_USER_ID].freeze
  private_constant :NEW_TOPIC_ACTIONS, :REPLY_ACTIONS, :SKIPPED_USER_IDS
end
