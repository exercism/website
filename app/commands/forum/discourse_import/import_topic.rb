# Imports one Discourse topic as a thread, with its posts, their edit
# history and likes, and its accepted answer as the thread's resolution. The
# thread keeps the topic's id and slug, and each post keeps its post number,
# so /t/<slug>/<id>/<number> on Discourse matches /forum/t/<slug>/<id>/<number>.
#
# Running it again for the same topic brings the thread up to date: it finds
# the thread by its id and each post by its Discourse id, rewrites them, and
# removes imported posts that are no longer in the topic. Everything happens
# in one transaction, so a topic is either imported whole or not at all.
#
# Deleted content isn't imported, as deleting on our forum removes it. A
# deleted or unlisted topic is left out, and removed if an earlier run imported
# it. A deleted reply is left out. A deleted opening post of a topic that is
# still there keeps its place with no content, as when its author deletes it
# here (see Forum::Post::Delete).
class Forum::DiscourseImport::ImportTopic
  include Mandate

  initialize_with :topic, :posts, :revisions, :likes, :answer, :destination, :users, :uploads, polls: {}

  def call
    return remove_imported_thread! if topic_deleted?
    return if first_post.nil?

    ActiveRecord::Base.transaction do
      thread = save_thread!
      remove_stale_posts!(thread)
      imported = kept_posts.map { |post| save_post!(thread, post) }
      link_replies!(imported)
      finish_thread!(thread, imported)
      thread
    end
  end

  private
  def save_thread!
    thread = Forum::Thread.find_by(id: topic[:id])
    # A thread written on our forum has this id, so the topic can't have it.
    raise Forum::DiscourseImport::ThreadIdTakenError, "Thread #{topic[:id]} wasn't imported" if thread && !thread.discourse_id

    thread ||= Forum::Thread.new(id: topic[:id])
    thread.assign_attributes(
      discourse_id: topic[:id],
      category: destination.category,
      track: destination.track,
      exercise: destination.exercise,
      user_id: users[topic[:user_id]],
      title: topic[:title].to_s.first(255),
      slug: topic[:slug].presence || topic[:title].to_s.parameterize.first(100).presence || "thread",
      views_count: topic[:views].to_i,
      pinned_at:,
      locked_at:,
      last_posted_at: topic[:created_at],
      # Old topics get their reputation from the scores the import is given
      # (see ImportReputation), so the hourly job never scores them.
      reputation_awarded: true,
      created_at: topic[:created_at],
      updated_at: topic[:updated_at]
    )
    # Discourse checked the topic when it was written. Our rules (such as the
    # title's minimum length) mustn't keep an old topic out.
    thread.save!(validate: false)
    thread
  end

  # Posts that Discourse moved to another topic or deleted. Posts written on our
  # forum (with no Discourse id) are left alone.
  def remove_stale_posts!(thread)
    stale = thread.posts.where.not(discourse_id: nil).where.not(discourse_id: kept_posts.pluck(:id))
    return unless stale.exists?

    Forum::Post.where(reply_to_post_id: stale.select(:id)).update_all(reply_to_post_id: nil)
    Forum::Thread.where(resolution_post_id: stale.select(:id)).update_all(resolution_post_id: nil)
    stale.destroy_all
  end

  def save_post!(thread, source)
    post = Forum::Post.find_or_initialize_by(discourse_id: source[:id])
    deleted = deleted?(source)
    history = deleted ? [] : revision_rows(source)
    post.assign_attributes(
      thread:,
      user_id: users[source[:user_id]],
      number: source[:post_number],
      content_markdown: deleted ? "" : convert(source[:raw], polls.fetch(source[:id], [])),
      deleted_at: deleted ? deleted_at(source) : nil,
      edited_at: history.last&.fetch(:created_at),
      revisions_count: history.size,
      created_at: source[:created_at],
      updated_at: source[:updated_at],
      **moderation_attributes
    )
    post.save!(validate: false)

    replace_revisions!(post, history)
    # The post's references count the images in its revisions, which are
    # written after the post is saved.
    post.update_uploaded_image_references
    replace_likes!(post, deleted ? [] : likes.fetch(source[:id], []))
    post
  end

  # Our revision N holds the text that the Nth edit replaced, and the person
  # who made that edit. Discourse's revision N + 1 holds both the text before
  # and after an edit, so the "before" side is ours. Edits that didn't change
  # the text (a new title or category) aren't revisions of the post.
  def revision_rows(source)
    revisions.fetch(source[:id], []).filter_map do |revision|
      before = raw_before(revision[:modifications])
      next if before.nil?

      { user_id: users[revision[:user_id]], content_markdown: convert(before), created_at: revision[:created_at] }
    end
  end

  def raw_before(modifications)
    changes = YAML.safe_load(modifications.to_s, permitted_classes: YAML_CLASSES, aliases: true)
    raw = changes.is_a?(Hash) ? changes["raw"] : nil
    raw.is_a?(Array) ? raw.first.to_s : nil
  rescue Psych::Exception
    nil
  end

  def replace_revisions!(post, history)
    post.revisions.delete_all
    return if history.empty?

    rows = history.each_with_index.map do |row, index|
      row.merge(post_id: post.id, number: index + 1, updated_at: row[:created_at])
    end
    Forum::PostRevision.insert_all!(rows)
    # delete_all left the association loaded and empty, and insert_all doesn't
    # add to it.
    post.revisions.reset
  end

  # Likes by people who are now the ghost user are dropped, because one user
  # can like a post only once.
  def replace_likes!(post, post_likes)
    post.likes.delete_all
    rows = post_likes.
      reject { |like| users.ghost?(like[:user_id]) }.
      uniq { |like| users[like[:user_id]] }.
      map { |like| { post_id: post.id, user_id: users[like[:user_id]], created_at: like[:created_at], updated_at: like[:created_at] } }
    Forum::Like.insert_all!(rows) if rows.any?
    post.update_column(:likes_count, rows.size)
  end

  def link_replies!(imported)
    by_number = imported.index_by(&:number)
    imported.each do |post|
      number = kept_posts.find { |source| source[:id] == post.discourse_id }[:reply_to_post_number]
      reply_to = by_number[number] if number && number != post.number
      post.update_column(:reply_to_post_id, reply_to&.id) if post.reply_to_post_id != reply_to&.id
    end
  end

  # The counts and the latest post are worked out here, from the posts that
  # aren't deleted, as Forum::Thread::UpdateCounts works them out.
  def finish_thread!(thread, imported)
    shown = imported.reject(&:deleted?)
    last = shown.max_by(&:number) || imported.min_by(&:number)
    thread.update_columns(
      # A deleted opening post still counts, as Forum::Thread::UpdateCounts counts it.
      posts_count: imported.size,
      # Discourse numbered its deleted posts and small actions too, so none of
      # their numbers is given out again.
      last_post_number: [thread.last_post_number, *posts.pluck(:post_number)].max,
      likes_count: shown.sum(&:likes_count),
      last_posted_at: last.created_at,
      last_post_user_id: last.user_id,
      resolution_post_id: resolution(imported)&.id,
      discourse_updated_at: topic[:changed_at]
    )
  end

  # The opening post can't be the answer, as with Forum::Thread::MarkResolution.
  def resolution(imported)
    return if answer.nil?

    post = imported.find { |candidate| candidate.discourse_id == answer[:post_id] }
    post if post && post.number != 1
  end

  # An old revision's polls aren't kept, so its polls show their options only.
  def convert(raw, post_polls = []) = Forum::DiscourseImport::ConvertMarkdown.(raw, uploads, polls: post_polls)

  # Pinned topics stay pinned, unless Discourse was about to unpin them.
  def pinned_at
    return if topic[:pinned_at].nil?
    return if topic[:pinned_until] && topic[:pinned_until] < Time.current

    topic[:pinned_at]
  end

  # Discourse doesn't keep when a topic was closed on the topic itself, but
  # it writes a small action post ("closed this topic") at that moment.
  # Archived topics are read-only, so they are locked here too.
  def locked_at
    return unless topic[:closed] || topic[:archived]

    action = posts.select { |post| CLOSING_ACTIONS.include?(post[:action_code]) }.max_by { |post| post[:created_at] }
    action ? action[:created_at] : topic[:updated_at]
  end

  def topic_deleted? = topic[:deleted_at].present? || (!topic[:visible] && Forum::DiscourseImport::LEAVE_OUT_UNLISTED)

  # An earlier run imported the topic before Discourse deleted it. A thread
  # written on our forum with this id is left alone.
  def remove_imported_thread!
    thread = Forum::Thread.find_by(id: topic[:id], discourse_id: topic[:id])
    Forum::Thread::Delete.(thread) if thread
    nil
  end

  # A post hidden after flags, or deleted by its author (which Discourse
  # shows as "post deleted by author"), counts as deleted.
  def deleted?(source) = source[:deleted_at].present? || source[:hidden] || source[:user_deleted]

  def deleted_at(source) = source[:deleted_at] || source[:hidden_at] || source[:updated_at]

  def moderation_attributes
    return {} unless Forum::Post.column_names.include?("moderation_status")

    { moderation_status: Forum::DiscourseImport::POST_MODERATION_STATUS }
  end

  # Only the opening post is kept when it is deleted.
  memoize
  def kept_posts
    posts.select do |post|
      post[:post_type] == Forum::DiscourseImport::REGULAR_POST_TYPE && post[:raw].present? &&
        (post[:post_number] == 1 || !deleted?(post))
    end
  end

  memoize
  def first_post = kept_posts.find { |post| post[:post_number] == 1 }

  CLOSING_ACTIONS = %w[closed.enabled autoclosed.enabled archived.enabled].freeze
  YAML_CLASSES = [Symbol, Time, Date, ActiveSupport::HashWithIndifferentAccess].freeze
  private_constant :CLOSING_ACTIONS, :YAML_CLASSES
end
