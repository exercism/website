class Solution::Comment::Update
  include Mandate

  initialize_with :comment, :content_markdown

  def call
    return false unless comment.update(content_markdown:)

    moderate_edit!

    Solution::InvalidateCloudflareCache.defer(comment.solution)

    # TODO: Readd this
    # CommentListChannel.notify!(comment.solution)

    true
  end

  private
  def moderate_edit!
    return unless comment.saved_change_to_content_markdown?

    Moderation::Moderate.(comment, edited: true)
  end
end
