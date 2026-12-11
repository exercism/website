class Forum::Thread::Create
  include Mandate

  initialize_with :user, :category, :title, :content_markdown, track: nil, exercise: nil, locale: nil

  def call
    raise Forum::CategoryModeratorsOnlyError unless category.accepts_threads_from?(user)

    ActiveRecord::Base.transaction do
      # The opening post waits for moderation until Moderation::Moderate gives
      # it a status, which lists the thread if the post needs no check.
      thread = Forum::Thread.create!(
        category:, user:, title:, track:, exercise:, locale:, last_posted_at: Time.current, last_post_user: user, visible: false
      )
      Forum::Post::Create.(thread, user, content_markdown)
      Forum::Draft.where(user:, key: Forum::Draft::NEW_THREAD_KEY).destroy_all
      Forum::Thread::Notify.defer(thread)
      thread.reload
    end
  end
end
