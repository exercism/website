class Forum::TagsController < Forum::BaseController
  before_action :use_tag!
  before_action :cache_public_page!

  def show
    threads = Forum::Thread::Retrieve.(tag: @tag, order: thread_order, page: params[:page])

    render inertia: "Forum/Tags/Show", props: {
      **Forum::AssembleThreadList.(threads, current_user),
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
end
