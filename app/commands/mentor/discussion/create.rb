class Mentor::Discussion::Create
  include Mandate

  initialize_with :mentor, :request, :iteration_idx, :content_markdown

  def call
    check_first_post!

    discussion = ActiveRecord::Base.transaction do
      request.lock!

      raise StudentCannotMentorThemselvesError if request.student == mentor
      raise SolutionLockedByAnotherMentorError unless request.lockable_by?(mentor)

      # Now we're in the happy path.
      # Mark the request as fulfilled, create the discussion
      # and a first post. If any of these fail then the
      # whole load need to fail.
      request.fulfilled!

      request.locks.where(locked_by: mentor).destroy_all

      Mentor::Discussion.create!(
        mentor:,
        request:,
        awaiting_student_since: Time.current
      ).tap { |d| process_discussion!(d) }
    end

    # This must be outside of the transaction above as it
    # changes the transaction isolation level
    Mentor::StudentRelationship::CacheNumDiscussions.(mentor, student)

    discussion
  end

  def process_discussion!(discussion)
    discussion_post = Mentor::DiscussionPost.create!(
      iteration:,
      discussion:,
      author: mentor,
      content_markdown:
    )
    Moderation::QueueCheck.(discussion_post) unless passed_inline_check?

    User::Notification::Create.(
      student,
      :mentor_started_discussion,
      discussion:,
      discussion_post:
    )
  end

  # A mentor below trusted has their first post checked before the discussion exists.
  # If Jev flags it, the request goes back into the queue and the mentor gets a moderator's review instead.
  # If Jev is down, the discussion is created and the post goes through the normal check.
  def check_first_post!
    return unless post_moderation_check&.flagged?

    request.locks.where(locked_by: mentor).destroy_all
    flag_mentor!
    raise MentorFirstPostFlaggedError
  end

  def flag_mentor!
    options = {
      reason: post_moderation_check.reason,
      flagged_question: post_moderation_check.flagged_question,
      text: content_markdown
    }

    if mentor.untrusted?
      Moderation::FlagUser.(mentor, source: :jev, **options)
    else
      Moderation::CreateItem.(mentor, mentor, :jev, **options)
    end
  end

  def passed_inline_check? = post_moderation_check.present? && !post_moderation_check.flagged?

  memoize
  def post_moderation_check
    return unless mentor.content_needs_checking?

    Moderation::CheckWithJev.(content_markdown)
  rescue Moderation::CheckWithJev::Unavailable
    nil
  end

  memoize
  def iteration
    request.solution.iterations.find_by!(idx: iteration_idx)
  end

  memoize
  def student
    request.solution.user
  end
end
