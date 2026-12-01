class Forum::SerializeDraft
  include Mandate

  initialize_with :draft

  def call
    return nil if draft.nil?

    {
      key: draft.key,
      title: draft.title,
      category_id: draft.category_id,
      tag_names: draft.tag_names || [],
      content_markdown: draft.content_markdown,
      updated_at: draft.updated_at.iso8601
    }
  end
end
