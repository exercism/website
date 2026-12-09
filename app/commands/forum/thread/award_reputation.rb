# Gives a reputation token to each person who helped the thread's opener, as
# Jev judges it (see Forum::Thread::DetermineHelpLevels). Tokens are never
# lowered or removed. If someone already has a token for the thread and earns
# a higher level, their token goes up to it.
class Forum::Thread::AwardReputation
  include Mandate

  LEVELS = %i[positive significant solved].freeze

  initialize_with :thread

  def call
    return unless claim!

    award_tokens_or_release!
  end

  private
  # A new post or a change of answer while Jev is scoring clears the flag
  # again, so the thread is scored again on the next run. If the award stops
  # part way, the thread goes back to waiting for the next run too.
  def award_tokens_or_release!
    award_tokens!
    awarded = true
  rescue Jev::Ask::Unavailable
    nil
  ensure
    release! unless awarded
  end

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

  # Only one run can claim a thread, so two runs never score the same thread at once.
  def claim! = Forum::Thread.where(id: thread.id, reputation_awarded: false).update_all(reputation_awarded: true) == 1
  def release! = Forum::Thread.where(id: thread.id).update_all(reputation_awarded: false)
end
