# Gives a reputation token to each person who helped the thread's opener, as
# Jev judges it (see Forum::Thread::DetermineHelpLevels). Tokens are never
# lowered or removed. If someone already has a token for the thread and earns
# a higher level, their token goes up to it.
class Forum::Thread::AwardReputation
  include Mandate

  LEVELS = %i[positive significant solved].freeze

  initialize_with :thread

  def call
    award_tokens!
    thread.update_column(:reputation_awarded, true)
  rescue Jev::Ask::Unavailable
    # The flag stays false, so the next run tries again.
  end

  private
  def award_tokens!
    Forum::Thread::DetermineHelpLevels.(thread).each do |user, level|
      token = User::ReputationToken::Create.(user, :forum_help, thread:, level:)
      raise_token!(token, level)
    end
  end

  def raise_token!(token, level)
    return if token.nil?
    return if LEVELS.index(token.level) >= LEVELS.index(level)

    token.update!(level:)
    User::ReputationPeriod::MarkForToken.(token)
  end
end
