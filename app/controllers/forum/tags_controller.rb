class Forum::TagsController < Forum::BaseController
  before_action :use_tag!
  before_action :cache_public_page!
  inertia_ssr!

  def show
    render_inertia "Forum/Tags/Show", props: {
      meta: forum_meta("Threads tagged #{@tag.name}"),
      threads: -> { SerializePaginatedCollection.(threads, serializer: Forum::SerializeThreads) },
      thread_states: -> { thread_states },
      tag: @tag.name,
      categories: -> { visible_categories },
      tags: -> { popular_tags },
      order: thread_order
    }
  end

  private
  def use_tag!
    @tag = Forum::Tag.find_by(name: params[:tag])
    render_404 unless @tag
  end

  memoize
  def threads = Forum::Thread::Retrieve.(tag: @tag, order: thread_order, page: params[:page])
end
