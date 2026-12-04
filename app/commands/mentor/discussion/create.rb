class Mentor::Discussion::Create
  include Mandate

  initialize_with :mentor, :request, :iteration_idx, :content_markdown

  def call
    guard_unsafe_content!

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
      content_markdown:,
      moderation_status: content_moderation_status
    )

    # If Jev was unavailable, the post is unchecked, and Moderate queues a later check.
    Moderation::Moderate.(discussion_post)

    User::Notification::Create.(
      student,
      :mentor_started_discussion,
      discussion:,
      discussion_post:
    )
  end

  # We check a new mentor's first post before the discussion exists. If Jev flags it,
  # we release the lock, so the request goes back into the queue, and a moderator reviews the post.
  def guard_unsafe_content!
    return unless content_moderation_status == :flagged

    request.locks.where(locked_by: mentor).destroy_all
    raise MentorFirstPostFlaggedError
  end

  # A missing post is checked as empty text, and the post's own validation rejects it later.
  memoize
  def content_moderation_status
    Moderation::CheckContent.(author: mentor, content: content_markdown.to_s, context: request.moderation_reply_context)
  end

  memoize
  def iteration = request.solution.iterations.find_by!(idx: iteration_idx)

  memoize
  def student = request.solution.user
end
