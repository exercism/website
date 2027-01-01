class Forum::Draft::Save
  include Mandate

  initialize_with :user, :key, :params

  def call
    draft = Forum::Draft.create_or_find_by!(user:, key:)
    created = draft.previously_new_record?
    draft.update!(
      title: params[:title],
      category: Forum::Category.find_by(key: params[:category_id]),
      track_slug: params[:track_slug].presence&.to_s,
      exercise_slug: params[:exercise_slug].presence&.to_s,
      locale: params[:locale].to_s.presence_in(Forum::THREAD_LOCALES),
      content_markdown: params[:content_markdown]
    )
    destroy_oldest_drafts! if created
    draft
  end

  private
  def destroy_oldest_drafts!
    Forum::Draft.where(user:).order(updated_at: :desc, id: :desc).offset(Forum::Draft::MAX_PER_USER).destroy_all
  end
end
