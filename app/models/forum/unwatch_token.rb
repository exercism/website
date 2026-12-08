# The token in a forum email's Unwatch link. It says who the email went to, the
# thread, and the category if the email came from a watched category, so the
# link works without signing in. It is signed with the app's secret, so nobody
# can make one for someone else, and it doesn't expire, like the
# communication preferences' unsubscribe token.
class Forum::UnwatchToken
  PURPOSE = :forum_unwatch

  attr_reader :user, :thread, :category

  def initialize(user:, thread:, category:)
    @user = user
    @thread = thread
    @category = category
  end

  def self.generate(user, thread, category)
    verifier.generate({ "user_id" => user.id, "thread_id" => thread.id, "category_key" => category&.key }, purpose: PURPOSE)
  end

  # Returns nil if the token is malformed, tampered with, or names something
  # that no longer exists.
  def self.read(token)
    data = verifier.verified(token.to_s, purpose: PURPOSE)
    return nil unless data.is_a?(Hash)

    user = User.find_by(id: data["user_id"])
    thread = Forum::Thread.find_by(id: data["thread_id"])
    return nil if user.nil? || thread.nil?

    new(user:, thread:, category: data["category_key"] && Forum::Category.find_by(key: data["category_key"]))
  end

  def self.verifier = Rails.application.message_verifier(PURPOSE)

  def watching_thread? = Forum::ThreadWatch.watching.exists?(user:, thread:)
  def watching_category? = category.present? && Forum::CategoryWatch.exists?(user:, category:)

  # A muted thread stays quiet, even in a watched category.
  def emailed_about_thread?
    return true if watching_thread?

    watching_category? && !Forum::ThreadWatch.exists?(user:, thread:, watching: false)
  end
end
