# One user who waits for a moderator's decision, with what the moderator needs to decide.
# Moderation::SerializeUsersToCheck loads the lists for every user at once and passes each user's share.
# A card for a flagged user is about one review item, which the moderator can dismiss.
class Moderation::SerializeUserToCheck
  include Mandate

  RECENT_TEXT_LENGTH = 240

  initialize_with :user, since: nil, reasons: [], dismissable_item: nil, content_counts: {}, recent_content: [], actions: []

  def call
    {
      handle: user.handle,
      name: user.name,
      avatar_url: user.avatar_url,
      is_in_purgatory: user.in_purgatory?,
      since: since&.iso8601,
      joined_at: user.created_at.iso8601,
      trust_level: user.trust_level,
      reputation: user.reputation,
      content_counts: content_counts.map { |label, count| { label:, count: } },
      reasons:,
      actions: Moderation::SerializeActions.(actions),
      recent_content: recent_content.map { |record| serialize_record(record) },
      links:
    }
  end

  private
  def serialize_record(record)
    {
      label: record.moderation_label,
      text: record.moderation_text.to_s.truncate(RECENT_TEXT_LENGTH),
      created_at: record.created_at.iso8601,
      url: record.moderation_url
    }
  end

  def links
    {
      # A user without a public profile has no page to link to.
      profile: user.profile? ? Exercism::Routes.profile_path(user.handle) : nil,
      approve: Exercism::Routes.approve_api_moderation_user_path(user.handle),
      disable: Exercism::Routes.disable_api_moderation_user_path(user.handle),
      dismiss: dismiss_link
    }
  end

  def dismiss_link
    return unless dismissable_item

    Exercism::Routes.dismiss_api_moderation_item_path(dismissable_item)
  end
end
