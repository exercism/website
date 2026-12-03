# Counts how much a user has written, for each kind of content that moderators decide on.
# Returns a hash of the content's label to the count, such as { "Mentoring post" => 3 }.
class Moderation::CountContentByType
  include Mandate

  initialize_with :user

  def call
    Moderation.content_classes.to_h do |klass|
      [klass.moderation_label, klass.where(klass.moderation_author_column => user.id).count]
    end
  end
end
