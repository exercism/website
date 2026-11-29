class Forum::Draft::Save
  include Mandate

  initialize_with :user, :key, :params

  def call
    draft = Forum::Draft.create_or_find_by!(user:, key:)
    draft.update!(
      title: params[:title],
      category_id: category_id,
      tag_names: Array(params[:tag_names]).map(&:to_s).first(10),
      content_markdown: params[:content_markdown]
    )
    draft
  end

  private
  def category_id = Forum::Category.where(id: params[:category_id]).pick(:id)
end
