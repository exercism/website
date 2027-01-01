class Forum::DiscourseImport::ImportTopic
  include Mandate

  initialize_with :topic, :posts, :revisions, :likes, :answer, :destination, :users, :uploads, polls: {}

  def call
    return if first_post.nil?
    return if destination.translation_category && kept_posts.size == 1

    ActiveRecord::Base.transaction do
      thread = save_thread!
      remove_stale_posts!(thread)
      imported = kept_posts.map { |post| save_post!(thread, post) }
      link_replies!(imported)
      finish_thread!(thread, imported)
      Forum::Thread::UpdateVisibility.(thread)
      Forum::Thread::UpdatePosters.(thread)
      thread
    end
  end

  private
  def save_thread!
    thread = Forum::Thread.find_or_initialize_by(id: topic[:id])
    thread.assign_attributes(
      discourse_id: topic[:id],
      category: destination.category,
      track: destination.track,
      exercise: destination.exercise,
      locale: destination.locale,
      user_id: users[topic[:user_id]],
      title: topic[:title].to_s.first(255),
      slug: topic[:slug].presence || topic[:title].to_s.parameterize.first(100).presence || "thread",
      views_count: topic[:views].to_i,
      pinned_at: nil,
      locked_at:,
      last_posted_at: topic[:created_at],
      # Mark the thread as awarded, so the hourly job never scores it, because ImportReputation scores old topics.
      reputation_awarded: true,
      created_at: topic[:created_at],
      updated_at: topic[:updated_at]
    )
    # Save without validating, because Discourse checked the topic when it was written and our newer rules mustn't keep it out.
    thread.save!(validate: false)
    thread
  end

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
    # Update the image references after the revisions are written, because the references count the revisions.
    post.update_uploaded_image_references
    replace_likes!(post, deleted ? [] : likes.fetch(source[:id], []))
    post
  end

  # Store the text from before each edit, which Discourse keeps as the "before" side of the edit's revision.
  # Skip a hidden revision and the one after it, because the next revision's "before" is the hidden revision's text.
  def revision_rows(source)
    post_revisions = revisions.fetch(source[:id], [])
    hidden = post_revisions.select { |revision| revision[:hidden] }.pluck(:number)
    post_revisions.filter_map do |revision|
      next if hidden.include?(revision[:number]) || hidden.include?(revision[:number] - 1)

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
    # Reset the association, because delete_all leaves it loaded and empty and insert_all doesn't add to it.
    post.revisions.reset
  end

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

  # Keep these counts the same as Forum::Thread::UpdateCounts works them out.
  def finish_thread!(thread, imported)
    shown = imported.reject(&:deleted?)
    last = shown.max_by(&:number) || imported.min_by(&:number)
    thread.update_columns(
      **Forum::Thread::CountPostsEveryoneSees.(thread),
      # Include every Discourse post number, because Discourse numbered deleted posts and small actions too.
      last_post_number: [thread.last_post_number, *posts.pluck(:post_number)].max,
      likes_count: shown.sum(&:likes_count),
      last_posted_at: last.created_at,
      last_post_user_id: last.user_id,
      resolution_post_id: resolution(imported)&.id,
      discourse_updated_at: topic[:changed_at]
    )
  end

  def resolution(imported)
    return if answer.nil?

    post = imported.find { |candidate| candidate.discourse_id == answer[:post_id] }
    post if post && post.number != 1
  end

  def convert(raw, post_polls = []) = Forum::DiscourseImport::ConvertMarkdown.(raw, uploads, polls: post_polls, users:)

  # Read when the topic was closed from its small action posts, because Discourse records it nowhere else.
  def locked_at
    return unless topic[:closed] || topic[:archived]

    action = posts.select { |post| CLOSING_ACTIONS.include?(post[:action_code]) }.max_by { |post| post[:created_at] }
    action ? action[:created_at] : topic[:updated_at]
  end

  def deleted?(source) = source[:deleted_at].present? || source[:hidden] || source[:user_deleted]

  def deleted_at(source) = source[:deleted_at] || source[:hidden_at] || source[:updated_at]

  def moderation_attributes
    return {} unless Forum::Post.column_names.include?("moderation_status")

    { moderation_status: Forum::DiscourseImport::POST_MODERATION_STATUS }
  end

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
