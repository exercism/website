# The posts that wait for a moderator's decision. Each post has one card, with every open item about it.
class Moderation::SerializePostsToCheck
  include Mandate

  initialize_with :items

  def call
    items.group_by(&:subject).map { |record, record_items| serialize_post(record, record_items) }
  end

  private
  def serialize_post(record, record_items)
    item = record_items.first
    {
      id: item.id,
      label: record.moderation_label,
      context: record.moderation_context,
      posted_at: record.created_at.iso8601,
      content: item.content_snapshot,
      flagged_at: item.created_at.iso8601,
      reject_consequence: record.moderation_reject_consequence,
      author: {
        handle: item.user.handle,
        avatar_url: item.user.avatar_url,
        links: { profile: Exercism::Routes.profile_path(item.user.handle) }
      },
      reasons: record_items.map { |record_item| reasons_by_id.fetch(record_item.id) },
      links: {
        context: record.moderation_url,
        approve: Exercism::Routes.approve_api_moderation_item_path(item),
        reject: Exercism::Routes.reject_api_moderation_item_path(item),
        disable_author: Exercism::Routes.disable_api_moderation_user_path(item.user.handle)
      }
    }
  end

  memoize
  def reasons_by_id = Moderation::SerializeReviewItems.(items).index_by { |reason| reason[:id] }
end
