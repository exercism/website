class User::DestroyAccount
  include Mandate

  initialize_with :user

  def call
    User::ResetAccount.(user)
    user.student_relationships.destroy_all
    user.mentor_relationships.destroy_all
    user.subscriptions.destroy_all
    user.payments.destroy_all

    # The log keeps a moderator's past decisions after their account is deleted.
    ModerationAction.where(actor: user).update_all(actor_id: User::GHOST_USER_ID)
    user.destroy
  end
end
