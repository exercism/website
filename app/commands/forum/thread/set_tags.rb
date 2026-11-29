class Forum::Thread::SetTags
  include Mandate

  initialize_with :thread, :tag_names

  def call
    tags = names.map { |name| Forum::Tag.create_or_find_by!(name:) }

    thread.thread_tags.where.not(tag_id: tags.map(&:id)).find_each(&:destroy!)
    (tags.map(&:id) - thread.thread_tags.pluck(:tag_id)).each do |tag_id|
      thread.thread_tags.create!(tag_id:)
    end
  end

  private
  def names = Array(tag_names).map { |n| Forum::Tag.normalize_name(n) }.compact_blank.uniq.first(MAX_TAGS)

  MAX_TAGS = 5
  private_constant :MAX_TAGS
end
