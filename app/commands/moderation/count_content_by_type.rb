# Counts how much each of these users has written, for each kind of content that moderators decide on.
# It runs one query for each kind of content, however many users there are.
# Returns a hash of user id to the counts by label, such as { 12 => { "Mentoring post" => 3 } }.
class Moderation::CountContentByType
  include Mandate

  initialize_with :users

  def call
    user_ids.index_with do |user_id|
      counts_by_class.to_h { |klass, counts| [klass.moderation_label, counts.fetch(user_id, 0)] }
    end
  end

  private
  memoize
  def counts_by_class
    Moderation.content_classes.index_with do |klass|
      klass.where(klass.moderation_author_column => user_ids).group(klass.moderation_author_column).count
    end
  end

  memoize
  def user_ids = users.map(&:id).uniq
end
