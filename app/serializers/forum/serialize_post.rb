# A post as the viewer sees it. Everyone gets a placeholder in place of an
# opening post that its author deleted (see Forum::Post::Delete). Others get a
# placeholder in place of a post that is pending moderation, and a deleted one in
# place of a disabled author's post (see Moderatable#moderation_visibility_for).
# Authors and moderators get the post with its moderation state, so the page can
# say why others don't see it. Moderators also get a post's open review item, so
# they can approve or delete a reported post that others still see as normal.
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
      reply_to_post_number:,
      content_markdown: post.content_markdown,
      content_html: post.content_html,
      likes_count: post.likes_count,
      revisions_count: post.revisions_count,
      is_resolution: post.resolution?,
      created_at: post.created_at.iso8601,
      edited_at: post.edited_at&.iso8601,
      is_deleted: false,
      is_being_checked: false,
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
      is_deleted: shown_as_deleted?,
      is_being_checked: !shown_as_deleted?,
      moderation: nil
    }
  end

  memoize
  def hidden? = post.deleted? || visibility == Moderatable::HIDDEN

  # A post others don't see shows as being checked while it waits for Jev, as
  # an opening post can in a thread others have replied to. A deleted post, or
  # one by a disabled author, shows as deleted.
  def shown_as_deleted?
    return true if post.deleted? || post.moderation_author_disabled?

    hidden? && !post.moderation_status.to_sym.in?(Forum::Post::AWAITING_CHECK_STATUSES)
  end

  # Nothing links to a reply that isn't on the viewer's page, such as one by a
  # disabled author, or one waiting for Jev (see Forum::Post.listed_for).
  def reply_to_post_number
    target = post.reply_to_post
    target.number if target&.listed_for?(viewer)
  end

  def pending? = visibility == Moderatable::PENDING

  memoize
  def visibility = post.moderation_visibility_for(viewer)

  # Why others don't see the post as normal, for its author and moderators. A
  # moderator also gets the open review item of a flagged post, or of a post by an
  # author in purgatory, to approve or reject it.
  # If someone reported a trusted author's post, others still see it as normal, and
  # only moderators get it, as reported, with its review item.
  def moderation
    return nil if moderation_state.nil?

    { state: moderation_state, review_item_id: }
  end

  # Disabling the author settles their posts, so a flagged post by a disabled
  # author no longer needs checking.
  memoize
  def moderation_state
    return "author_disabled" if post.moderation_author_disabled?
    return "awaiting_check" if post.moderation_status.to_sym.in?(Forum::Post::AWAITING_CHECK_STATUSES)
    return "flagged" if post.moderation_flagged?
    return "author_in_purgatory" if post.user.in_purgatory?

    "reported" if open_review_item_id
  end

  def review_item_id
    return nil unless moderation_state.in?(%w[flagged author_in_purgatory reported])

    open_review_item_id
  end

  memoize
  def open_review_item_id
    return nil unless Forum.moderator?(viewer)
    return review_item_ids[post.id] if review_item_ids

    post.moderation_items.open_items.minimum(:id)
  end
end
