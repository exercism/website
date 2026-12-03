class Mentor::DiscussionPost::Update
  include Mandate

  initialize_with :post, :content_markdown

  def call
    return false unless post.update(content_markdown:)

    Moderation::HandleContent.(post, edited: true) if post.saved_change_to_content_markdown?
    true
  end
end
