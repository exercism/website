# The token in a forum email's Unwatch link. It says who the email went to, the
# thread, and the category if the email was about a new thread in a category
# they watch, so the link works without signing in. If they watch only part of
# the category, such as one track, the filter says which part (see
# Forum::CategoryWatch#filter). The token is signed with the app's secret, so nobody
# can make one for someone else, and it doesn't expire, like the
# communication preferences' unsubscribe token.
class Forum::UnwatchToken
  PURPOSE = :forum_unwatch

  attr_reader :user, :thread, :category, :filter

  def initialize(user:, thread:, category:, filter:)
    @user = user
    @thread = thread
    @category = category
    @filter = filter
  end

  def self.generate(user, thread, category, filter = {})
    verifier.generate(
      { "user_id" => user.id, "thread_id" => thread.id, "category_key" => category&.key, "filter" => filter.stringify_keys },
      purpose: PURPOSE
    )
  end

  # Returns nil if the token is malformed, tampered with, or names something
  # that no longer exists.
  def self.read(token)
    data = verifier.verified(token.to_s, purpose: PURPOSE)
    return nil unless data.is_a?(Hash)

    user = User.find_by(id: data["user_id"])
    thread = Forum::Thread.find_by(id: data["thread_id"])
    return nil if user.nil? || thread.nil?

    new(
      user:, thread:,
      category: data["category_key"] && Forum::Category.find_by(key: data["category_key"]),
      # Tokens in older emails have no filter.
      filter: data["filter"].to_h.symbolize_keys
    )
  end

  def self.verifier = Rails.application.message_verifier(PURPOSE)
end
