class Forum::CategoriesController < Forum::BaseController
  before_action :use_category!
  before_action :cache_public_page!
  inertia_ssr!

  def show
    render_inertia "Forum/Categories/Show", props: {
      meta: forum_meta(@category.name, description: @category.description),
      threads: -> { SerializePaginatedCollection.(threads, serializer: Forum::SerializeThreads) },
      thread_states: -> { thread_states },
      category: -> { Forum::SerializeCategory.(@category, subcategories: visible_subcategories) },
      parent: -> { @category.parent && Forum::SerializeCategory.(@category.parent) },
      categories: -> { visible_categories },
      order: thread_order
    }
  end

  private
  def use_category!
    @category = Forum::Category.from_path([params[:slug], params[:subslug]].compact.join("/"))
    render_404 unless @category&.visible_to?(current_user)
  end

  memoize
  def threads
    Forum::Thread::Retrieve.(
      category: @category, order: thread_order, page: params[:page], include_staff_only: @category.staff_only?
    )
  end

  def visible_subcategories = @category.subcategories.visible_to(current_user)
end
