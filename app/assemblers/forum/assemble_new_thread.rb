# What the composer needs to write a new thread.
class Forum::AssembleNewThread
  include Mandate

  initialize_with :user

  def call
    {
      categories: Forum::SerializeCategories.(Forum::Category.visible_to(user)),
      tag_suggestions: Forum::Tag.most_used.pluck(:name),
      draft: Forum::SerializeDraft.(Forum::Draft.find_by(user:, key: Forum::Draft::NEW_THREAD_KEY))
    }
  end
end
