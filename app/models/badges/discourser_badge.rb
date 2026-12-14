module Badges
  # Someone joins the forum when others can first see a thread or reply they
  # wrote. Forum::Post queues the award whenever a post's moderation status
  # changes, so a post held back for Jev or a moderator counts once it is
  # cleared, and a rejected post never counts.
  class DiscourserBadge < Badge
    seed "Discourser",
      :common,
      'discourser',
      "Joined Exercism's forum"

    def self.worth_queuing?(post:) = post.shown_to_others? && !post.user.has_badge?(:discourser)

    def award_to?(user) = Forum::Post.where(user:).shown_to_others.exists?

    def send_email_on_acquisition? = false
  end
end
