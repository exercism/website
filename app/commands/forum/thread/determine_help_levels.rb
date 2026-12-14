# Asks Jev who helped the thread's opener, and returns the level of reputation
# token each helper earns, keyed by user. People who didn't help are left out.
# Jev's answers are kept in a Forum::ThreadReputationCheck, so we can explain the result.
class Forum::Thread::DetermineHelpLevels
  include Mandate

  CONTEXT = "This is a thread from Exercism's community forum, where people practise coding skills together " \
            "and help each other. We award reputation points to each person who materially contributed to the thread.".freeze
  NEEDS_HELP_QUESTION = "Is this conversation a student requiring help or guidance?".freeze
  SOLVER_QUESTION = "Who gave the solution to the OP's problem?".freeze
  NOBODY = "nobody".freeze
  CONTRIBUTION_LEVELS = { "1" => :positive, "3" => :significant }.freeze

  # A whole thread takes Jev longer to read than a single post does.
  TIMEOUT_SECONDS = 30

  # Caps what Jev reads of a long thread: the first posts, as the help usually
  # comes early, and the answer. Only people with a post among these can earn
  # a token.
  MAX_POSTS = 50
  MAX_POST_LENGTH = 3_000

  initialize_with :thread

  def call
    return {} if helpers.empty?

    levels.tap { record_check! }
  end

  private
  def levels
    return {} unless needs_help?

    helpers.index_with { |helper| level_for(helper) }.compact
  end

  def level_for(helper)
    return :solved if helper == solver

    CONTRIBUTION_LEVELS[contributions.fetch(helper)]
  end

  def questions
    {
      **helpers.to_h { |helper| [contribution_key(helper), contribution_question(helper)] },
      needs_help: { type: "noul", instructions: NEEDS_HELP_QUESTION },
      solver: { type: "choice", instructions: SOLVER_QUESTION, criteria: [*helpers.map(&:handle), NOBODY].index_with(nil) }
    }
  end

  def contribution_question(helper)
    { type: "choice", instructions: contribution_instructions(helper), criteria: { "0" => nil, "1" => nil, "3" => nil } }
  end

  def contribution_instructions(helper)
    "Did @#{helper.handle} make a meaningful contribution to @#{opener.handle} getting unstuck in this thread, " \
      "in comparison to the other people? Award 0 for no contribution, 1 for a positive contribution and 3 for " \
      "a significant contribution. If the response is about work done to fix something broken in Exercism's " \
      "ecosystem (e.g. updating an exercise, fixing a bug in tooling), award 0 points. If the contribution is " \
      "about a subsequent or tangential discussion that does not help @#{opener.handle}, award 0."
  end

  def state
    {
      context: CONTEXT,
      thread_title: thread.title,
      posts: posts.map do |post|
        {
          number: post.number,
          author: post.user.handle,
          body: post.content_markdown.truncate(MAX_POST_LENGTH),
          **(post.id == thread.resolution_post_id ? { marked_as_answer: true } : {})
        }
      end
    }
  end

  # Jev's choice of solver only counts if Jev also scored their contribution above 0.
  memoize
  def solver
    helper = helpers.find { |candidate| candidate.handle == scores[:solver] }
    helper if helper && contributions.fetch(helper) != "0"
  end

  memoize
  def scores
    {
      needs_help: answers.fetch("needs_help").fetch("noul").to_f,
      solver: answers.fetch("solver").fetch("choice").to_s,
      contributions: helpers.index_with { |helper| answers.fetch(contribution_key(helper)).fetch("choice").to_s }
    }
  rescue KeyError, TypeError, NoMethodError => e
    raise Jev::Ask::Unavailable, "Jev sent an answer we couldn't read: #{e.message}"
  end

  def record_check!
    Forum::ThreadReputationCheck.create!(
      thread:,
      answers: {
        needs_help: answers["needs_help"],
        solver: with_user_ids(answers["solver"]),
        contributions: helpers.to_h { |helper| [helper.id, answers[contribution_key(helper)]] }
      }
    )
  end

  # Handles can change, and shouldn't be kept once an account is deleted.
  def with_user_ids(answer)
    ids = helpers.to_h { |helper| [helper.handle, helper.id] }
    answer.merge(
      "choice" => ids.fetch(answer["choice"], answer["choice"]),
      "probabilities" => answer["probabilities"]&.transform_keys { |handle| ids.fetch(handle, handle) }
    )
  end

  # Everyone who posted, apart from the opener and the system and ghost users.
  memoize
  def helpers
    posts.map(&:user).uniq.reject { |user| user.id == opener.id || user.system? || user.ghost? }
  end

  # Only the posts everyone can read, so deleted posts and posts waiting for moderation are left out.
  # The answer always goes in, even in a thread too long to send whole.
  memoize
  def posts
    shown = thread.posts.shown_to_others.includes(:user)
    answer = shown.find_by(id: thread.resolution_post_id) if thread.resolution_post_id
    [*shown.limit(MAX_POSTS), answer].compact.uniq
  end

  memoize
  def answers = Jev::Ask.(state, questions, timeout: TIMEOUT_SECONDS)

  def needs_help? = scores[:needs_help] >= 0.5
  def contributions = scores[:contributions]
  def contribution_key(helper) = "contribution:#{helper.handle}"
  def opener = thread.user
end
