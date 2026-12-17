class Forum::DiscourseImport::DetermineDestinationKey
  include Mandate

  initialize_with :discourse_path

  def call
    return categories[discourse_path] if categories.key?(discourse_path)
    return Forum::DiscourseImport::TRACK_CATEGORY_DESTINATION if Forum::DiscourseImport.track_category?(discourse_path)
    return categories[wildcard] if discourse_path.include?("/") && categories.key?(wildcard)

    :unmapped
  end

  private
  def wildcard = "#{discourse_path.split('/').first}/*"
  def categories = Forum::DiscourseImport::CATEGORIES
end
