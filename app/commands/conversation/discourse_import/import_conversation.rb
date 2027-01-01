class Conversation::DiscourseImport::ImportConversation
  include Mandate

  initialize_with :user_ids, :posts, :users, :uploads

  def call
    # Use a savepoint, so a failed conversation leaves nothing behind and the run carries on.
    Conversation.transaction(requires_new: true) do
      created = conversation.previously_new_record?
      add_participants!
      imported = new_posts.filter_map { |post| import_post(post) }
      update_conversation!
      { conversation:, created:, imported: imported.size, skipped: posts.size - imported.size }
    end
  end

  private
  def add_participants!
    return unless conversation.previously_new_record?

    user_ids.each { |user_id| conversation.participants.create!(user_id:) }
  end

  def new_posts
    imported = conversation.messages.where(discourse_post_id: posts.pluck(:id)).pluck(:discourse_post_id).to_set
    posts.reject { |post| imported.include?(post[:id]) }
  end

  # Skip validation, because the length limit is for new messages only.
  def import_post(post)
    user_id = author_id(post)
    return if user_id.nil?

    uploads.user_id = user_id
    content_markdown = Forum::DiscourseImport::ConvertMarkdown.(post[:raw], uploads, users:)
    return if content_markdown.blank?

    conversation.messages.new(
      user_id:, content_markdown:, discourse_post_id: post[:id],
      created_at: post[:created_at], updated_at: post[:updated_at]
    ).tap { |message| message.save!(validate: false) }
  end

  def author_id(post) = users[post[:user_id]] || ghost_id

  memoize
  def ghost_id
    User::GHOST_USER_ID if User.exists?(User::GHOST_USER_ID)
  end

  def update_conversation!
    latest = conversation.messages.order(:id).last
    return unless latest

    conversation.update!(last_message_at: conversation.messages.maximum(:created_at))
    conversation.participants.
      where("last_read_message_id < ?", latest.id).
      update_all(last_read_message_id: latest.id, updated_at: Time.current)
  end

  memoize
  def conversation = Conversation.create_or_find_by!(participants_key: Conversation::DetermineParticipantsKey.(user_ids))
end
