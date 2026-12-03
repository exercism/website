class Forum::SerializeCategory
  include Mandate

  initialize_with :category, subcategories: nil

  def call
    {
      id: category.id,
      slug: category.slug,
      path: category.path_slug,
      name: category.name,
      description: category.description,
      parent_id: category.parent_id,
      threads_count: category.threads_count,
      is_staff_only: category.staff_only?,
      is_moderators_only_threads: category.moderators_only_threads?,
      is_track_specific: category.track_specific?
    }.tap do |data|
      data[:subcategories] = subcategories.map { |c| Forum::SerializeCategory.(c) } unless subcategories.nil?
    end
  end
end
