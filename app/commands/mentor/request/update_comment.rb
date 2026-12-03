class Mentor::Request::UpdateComment
  include Mandate

  initialize_with :request, :comment_markdown

  def call
    return false unless request.update(comment_markdown:)

    Moderation::HandleContent.(request, edited: true) if request.saved_change_to_comment_markdown?
    true
  end
end
