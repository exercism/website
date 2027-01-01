class Forum::SerializeCategory
  include Mandate

  # Serializing many categories? Pass the counts, so the cache is read once.
  initialize_with :category, subcategories: nil, threads_counts: nil

  def call
    {
      id: category.key,
      slug: category.slug,
      path: category.path_slug,
      name: category.name,
      description: category.description,
      parent_id: category.parent&.key,
      threads_count: counts.fetch(category.key, 0),
      audience: category.audience,
      is_moderators_only_threads: category.moderators_only_threads?,
      is_track_specific: category.track_specific?,
      is_locale_specific: category.locale_specific?
    }.tap do |data|
      data[:locales] = Forum::RetrieveThreadLocales.() if category.locale_specific?
      data[:subcategories] = subcategories.map { |c| Forum::SerializeCategory.(c, threads_counts: counts) } unless subcategories.nil?
    end
  end

  private
  memoize
  def counts = threads_counts || Forum::Category::RetrieveThreadsCounts.()
end
