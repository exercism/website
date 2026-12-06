# A thread in the forum bar's quick search. It has only what the dropdown shows.
class Forum::SerializeQuickSearchThread
  include Mandate

  initialize_with :thread

  def call
    {
      id: thread.id,
      title: thread.title,
      path: "/forum/t/#{thread.slug}/#{thread.id}",
      category: thread.category.name,
      is_resolved: thread.resolved?
    }
  end
end
