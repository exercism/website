# A deleted reply stays in its place as a placeholder. Only moderators get what it
# said, and who wrote it. Others get a placeholder in place of a post that is
# pending moderation, and a deleted one in place of a disabled author's post (see
# Moderatable#moderation_visibility_for). The placeholder says whether the post
# is flagged, because others see a flagged post as being checked. Authors and
# moderators get the post with its moderation state, so the page can say why
# others don't see it. Moderators also get a post's open review item, so they
# can approve or delete a reported post that others still see as normal.
#
# To serialize many posts, pass review_item_ids from Forum::Post::RetrieveReviewItemIds,
# so the items are found in one query.
class Forum::SerializePost
  include Mandate

  initialize_with :post, :viewer, review_item_ids: nil

  def call
    return placeholder if hidden? || pending?

    {
      id: post.id,
      thread_id: post.thread_id,
      number: post.number,
      author: Forum::SerializeAuthor.(post.user),
      reply_to_post_number: post.reply_to_post&.number,
      content_markdown: post.content_markdown,
      content_html: post.content_html,
      likes_count: post.likes_count,
      revisions_count: post.revisions_count,
      is_resolution: post.resolution?,
      created_at: post.created_at.iso8601,
      edited_at: post.edited_at&.iso8601,
      is_deleted: post.deleted?,
      is_being_checked: false,
      is_flagged: false,
      moderation:
    }
  end

  private
  def placeholder
    {
      id: post.id,
      thread_id: post.thread_id,
      number: post.number,
      author: nil,
      reply_to_post_number: nil,
      content_markdown: "",
      content_html: "",
      likes_count: 0,
      revisions_count: 0,
      is_resolution: false,
      created_at: post.created_at.iso8601,
      edited_at: nil,
      is_deleted: hidden?,
      is_being_checked: !hidden?,
      is_flagged: !hidden? && post.moderation_flagged?,
      moderation: nil
    }
  end

  memoize
  def hidden? = (post.deleted? && !Forum.moderator?(viewer)) || visibility == Moderatable::HIDDEN

  def pending? = visibility == Moderatable::PENDING

  memoize
  def visibility = post.moderation_visibility_for(viewer)

  # Why others don't see the post as normal, for its author and moderators. A
  # moderator also gets the open review item for a flagged post, to approve or reject it.
  # If someone reported a trusted author's post, others still see it as normal, and
  # only moderators get it, as reported, with its review item.
  def moderation
    return nil if moderation_state.nil?

    { state: moderation_state, review_item_id: }
  end

  memoize
  def moderation_state
    return nil if post.deleted?
    return "awaiting_check" if post.moderation_status.to_sym.in?(Forum::Post::AWAITING_CHECK_STATUSES)
    return "flagged" if post.moderation_flagged?
    return "author_in_purgatory" if post.user.in_purgatory?
    return "author_disabled" if post.user.disabled?

    "reported" if open_review_item_id
  end

  def review_item_id
    return nil unless moderation_state.in?(%w[flagged reported])

    open_review_item_id
  end

  memoize
  def open_review_item_id
    return nil unless Forum.moderator?(viewer)
    return review_item_ids[post.id] if review_item_ids

    post.moderation_items.open_items.minimum(:id)
  end
end
