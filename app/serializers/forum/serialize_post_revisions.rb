class Forum::SerializePostRevisions
  include Mandate

  initialize_with :revisions

  def call
    revisions.includes(user: :profile).map do |revision|
      {
        number: revision.number,
        content_markdown: revision.content_markdown,
        author: Forum::SerializeAuthor.(revision.user),
        created_at: revision.created_at.iso8601
      }
    end
  end
end
