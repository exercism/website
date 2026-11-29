class Forum::SerializeTags
  include Mandate

  initialize_with :tags

  def call = tags.map { |tag| { name: tag.name, threads_count: tag.threads_count } }
end
