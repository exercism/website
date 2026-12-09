class User::ResetAccount
  include Mandate

  initialize_with :user

  def call
    # Do this before anything else. reset_associations! would delete these
    # anyway, but UserTrack::Reset destroys its tokens one-by-one, and each
    # destroy fires an after_commit that recalculates the user's reputation.
    # Clearing them upfront (without callbacks) makes that a no-op. The
    # reputation is explicitly zeroed below.
    user.reputation_tokens.delete_all

    reset_tracks!
    reset_mentoring!
    reset_forum!
    reset_associations!
    reset_uploaded_images!
    reset_badges!
    reassign_to_ghost!

    user.update(
      reputation: 0,
      bio: nil,
      avatar_url: nil,
      location: nil,
      pronouns: nil,
      became_mentor_at: nil
    )

    user.avatar&.destroy
    User::RemoveRoles.defer(user, user.roles.to_a)
    User::IncrementVersion.(user)
  end

  def reset_tracks!
    # If someone has submitted solutions then left a user track,
    # then we won't reset those solutions and things will break.
    # So we need to temporarily recreate the user tracks here.
    existing_track_ids = user.user_tracks.pluck(:track_id)
    user.solutions.joins(:exercise).distinct.pluck(:track_id).each do |track_id|
      next if existing_track_ids.include?(track_id)

      UserTrack.create!(user:, track_id:)
    end

    user.user_tracks.each do |user_track|
      UserTrack::Destroy.(user_track)
    end

    # These models have no destroy callbacks or dependents, so deleting them
    # in one statement rather than row-by-row is safe.
    user.viewed_community_solutions.delete_all
    user.viewed_exercise_approaches.delete_all
  end

  def reset_mentoring!
    Mentor::Request.where(student_id: user.id).pending.delete_all
    Mentor::Request.where(student_id: user.id).update_all(student_id: User::GHOST_USER_ID)

    user.mentor_discussions.update_all(mentor_id: User::GHOST_USER_ID)
    user.mentor_discussion_posts.update_all(user_id: User::GHOST_USER_ID)
    user.mentor_testimonials.update_all(mentor_id: User::GHOST_USER_ID)
    user.provided_testimonials.update_all(student_id: User::GHOST_USER_ID)
    user.submission_representations.update_all(mentored_by_id: nil)
  end

  def reset_forum! = Forum::ResetUser.(user)

  # This comes after the forum and conversations, so that images that only
  # their drafts and deleted messages showed are destroyed.
  def reset_uploaded_images! = UploadedImage::ResetUser.(user)

  def reassign_to_ghost!
    user.problem_reports.update_all(user_id: User::GHOST_USER_ID)
  end

  def reset_associations!
    user.profile&.destroy
    user.activities.delete_all
    user.notifications.delete_all
    user.reputation_tokens.delete_all
    user.reputation_periods.delete_all
    user.track_mentorships.delete_all
    user.scratchpad_pages.delete_all
    user.solution_stars.delete_all
    user.challenges.delete_all
    Conversation::DeleteForUser.(user)
  end

  def reset_badges!
    user.acquired_badges.
      where.not(badge: user.badges.filter { |badge| badge.award_to?(user) }).
      delete_all
  end
end
