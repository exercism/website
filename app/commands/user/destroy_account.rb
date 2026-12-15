class User::DestroyAccount
  include Mandate

  initialize_with :user

  def call
    User::ResetAccount.(user)
    user.student_relationships.destroy_all
    user.mentor_relationships.destroy_all
    user.subscriptions.destroy_all
    user.payments.destroy_all

    reassign_content_to_ghost!
    detach_from_content!
    leave_tasks!
    user.destroy
  end

  private
  # The site keeps showing this content after the account is deleted,
  # credited to the ghost user.
  def reassign_content_to_ghost!
    # The log keeps a moderator's past decisions after their account is deleted.
    ModerationAction.where(actor: user).update_all(actor_id: User::GHOST_USER_ID)
    Exercise::Representation.where(feedback_author: user).update_all(feedback_author_id: User::GHOST_USER_ID)
    Exercise::Representation.where(feedback_editor: user).update_all(feedback_editor_id: User::GHOST_USER_ID)
    CommunityVideo.where(submitted_by: user).update_all(submitted_by_id: User::GHOST_USER_ID)
    BlogPost.where(author: user).update_all(author_id: User::GHOST_USER_ID)
    CommunityStory.where(interviewer: user).update_all(interviewer_id: User::GHOST_USER_ID)
    CommunityStory.where(interviewee: user).update_all(interviewee_id: User::GHOST_USER_ID)
    SiteUpdate.where(author: user).update_all(author_id: User::GHOST_USER_ID)
  end

  # Tasks stop waiting on the user and stop listing them as a contributor.
  def leave_tasks!
    TaskPerson.where(user:).delete_all
    TaskWatch.where(user:).delete_all
  end

  def detach_from_content!
    CommunityVideo.where(author: user).update_all(author_id: nil)
    Submission::Representation.where(mentor_id: user.id).update_all(mentor_id: nil)
  end
end
