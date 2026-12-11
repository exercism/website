# A thread in the forum bar's quick search. It has only what the dropdown shows.
class Forum::SerializeQuickSearchThread
  include Mandate

  initialize_with :thread

  def call
    {
      id: thread.id,
      title: thread.title,
      title_html: thread.title_html,
      path: Exercism::Routes.forum_thread_path(thread.slug, thread),
      category: thread.category.name,
      is_resolved: thread.resolved?
    }
  end
end
