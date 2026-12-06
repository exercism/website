class Mentor::Request::UpdateComment
  include Mandate

  initialize_with :request, :comment_markdown

  def call
    return false unless request.update(comment_markdown:)

    moderate_edit!

    true
  end

  private
  def moderate_edit!
    return unless request.saved_change_to_comment_markdown?

    Moderation::Moderate.(request, edited: true)
  end
end
