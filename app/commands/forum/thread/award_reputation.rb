# Gives a reputation token to each person who helped the thread's opener, as
# Jev judges it (see Forum::Thread::DetermineHelpLevels). Tokens are never
# lowered or removed. If someone already has a token for the thread and earns
# a higher level, their token goes up to it.
#
# If Jev fails, this raises, and the thread stays waiting for its reputation.
class Forum::Thread::AwardReputation
  include Mandate

  LEVELS = %i[positive significant solved].freeze

  initialize_with :thread

  def call
    award_tokens!
    thread.update_columns(reputation_awarded: true, reputation_queued_at: nil)
  end

  private
  def award_tokens!
    Forum::Thread::DetermineHelpLevels.(thread).each do |user, level|
      User::ReputationToken::Create.(user, :forum_help, thread:, level:)&.tap do |token|
        token.update!(level:) if LEVELS.index(level) > LEVELS.index(token.level)
      end
    end
  end
end
