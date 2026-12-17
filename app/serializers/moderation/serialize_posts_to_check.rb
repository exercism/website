# The posts that wait for a moderator's decision. Each post has one card, with every open item about it.
class Moderation::SerializePostsToCheck
  include Mandate

  initialize_with :items

  def call
    preload_contexts!
    items.group_by(&:subject).map { |record, record_items| serialize_post(record, record_items) }
  end

  private
  # Each kind of post reads its context and link from the records around it.
  # An item loads its subject and its record as separate objects, so both get them.
  SUBJECT_PRELOADS = {
    "Forum::Post" => :thread,
    "Mentor::DiscussionPost" => [:author, { discussion: %i[mentor student exercise track] }],
    "Mentor::Request" => %i[track exercise],
    "Solution::Comment" => { solution: %i[user exercise track] }
  }.freeze
  private_constant :SUBJECT_PRELOADS

  def preload_contexts!
    items.flat_map { |item| [item.subject, item.record] }.compact.group_by(&:class).each do |klass, records|
      ActiveRecord::Associations::Preloader.new(records:, associations: SUBJECT_PRELOADS.fetch(klass.name, [])).()
    end
  end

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
      # What rejecting an edit puts back, such as a thread's old title.
      replaced_text: item.replaced_text,
      author: {
        handle: item.user.handle,
        avatar_url: item.user.avatar_url,
        # A user without a public profile has no page to link to.
        links: { profile: item.user.profile? ? Exercism::Routes.profile_path(item.user.handle) : nil }
      },
      reasons: record_items.map { |record_item| reasons_by_id.fetch(record_item.id) },
      links: {
        context: record.moderation_url,
        approve: Exercism::Routes.approve_api_moderation_item_path(item),
        reject: Exercism::Routes.reject_api_moderation_item_path(item),
        disable_author: Exercism::Routes.disable_api_moderation_user_path(
          item.user.handle, content_type: item.subject_type, content_id: item.subject_id
        )
      }
    }
  end

  memoize
  def reasons_by_id = Moderation::SerializeReviewItems.(items).index_by { |reason| reason[:id] }
end
