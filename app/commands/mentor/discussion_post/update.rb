class Mentor::DiscussionPost::Update
  include Mandate

  initialize_with :post, :content_markdown

  def call
    return false unless post.update(content_markdown:)

    moderate_edit!

    true
  end

  private
  def moderate_edit!
    return unless post.saved_change_to_content_markdown?

    Moderation::Moderate.(post, edited: true)
  end
end
