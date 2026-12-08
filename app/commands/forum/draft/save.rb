class Forum::Draft::Save
  include Mandate

  initialize_with :user, :key, :params

  def call
    draft = Forum::Draft.create_or_find_by!(user:, key:)
    draft.update!(
      title: params[:title],
      category: Forum::Category.find_by(key: params[:category_id]),
      track_slug: params[:track_slug].presence&.to_s,
      exercise_slug: params[:exercise_slug].presence&.to_s,
      content_markdown: params[:content_markdown]
    )
    draft
  end
end
