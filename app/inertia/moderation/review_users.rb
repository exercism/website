# The queue of flagged users for moderators to review
# (pages/Moderation/ReviewUsers/Index.tsx)
class Inertia::Moderation::ReviewUsers < Inertia::Moderation::Page
  component "Moderation/ReviewUsers/Index"

  def props = { **super, users: computed { users } }

  private
  def users
    Moderation::SerializeUsersToCheck.(
      Moderation::RetrieveUsersInPurgatory.().to_a,
      Moderation::RetrieveOpenItems.(:users, moderator: user).to_a,
      moderator: user
    )
  end
end
