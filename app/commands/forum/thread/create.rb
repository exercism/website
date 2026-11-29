class Forum::Thread::Create
  include Mandate

  initialize_with :user, :category, :title, :content_markdown, tag_names: []

  def call
    ActiveRecord::Base.transaction do
      thread = Forum::Thread.create!(category:, user:, title:, last_posted_at: Time.current, last_post_user: user)
      Forum::Post::Create.(thread, user, content_markdown)
      Forum::Thread::SetTags.(thread, tag_names)
      Forum::Draft.where(user:, key: Forum::Draft::NEW_THREAD_KEY).delete_all
      thread.reload
    end
  end
end
