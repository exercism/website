# Imports the Discourse topics between one set of people as one
# conversation, with their messages in date order. It can run again: posts
# imported before are skipped, so a later run only adds the new ones.
#
# The imported messages are history, so they count as read for everyone in
# the conversation, and they send no emails.
class Conversation::DiscourseImport::ImportConversation
  include Mandate

  # user_ids are the people's Exercism user ids. posts are the topics' posts,
  # oldest first (see Conversation::DiscourseImport::Source#posts).
  initialize_with :user_ids, :posts, :users, :uploads

  def call
    # A savepoint, so that a conversation that fails leaves nothing behind
    # and the run can carry on with the next one.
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

  # A message with nothing left after converting it is left out. The length
  # limit is for new messages, so an old long one isn't refused.
  def import_post(post)
    user_id = author_id(post)
    return if user_id.nil?

    uploads.user_id = user_id
    content_markdown = Forum::DiscourseImport::ConvertMarkdown.(post[:raw], uploads, users:, math: false)
    return if content_markdown.blank?

    conversation.messages.new(
      user_id:, content_markdown:, discourse_post_id: post[:id],
      created_at: post[:created_at], updated_at: post[:updated_at]
    ).tap { |message| message.save!(validate: false) }
  end

  # A message from someone without an Exercism account goes to the ghost
  # user, as when a user deletes their account.
  def author_id(post) = users[post[:user_id]] || ghost_id

  memoize
  def ghost_id
    User::GHOST_USER_ID if User.exists?(User::GHOST_USER_ID)
  end

  # The conversation sorts by its latest message, and everything imported
  # counts as read, without moving anyone's mark backwards.
  def update_conversation!
    latest = conversation.messages.order(:id).last
    return unless latest

    conversation.update!(last_message_at: conversation.messages.maximum(:created_at))
    conversation.participants.
      where("last_read_message_id < ?", latest.id).
      update_all(last_read_message_id: latest.id, updated_at: Time.current)
  end

  memoize
  def conversation = Conversation.create_or_find_by!(participants_key: Conversation.participants_key_for(user_ids))
end
