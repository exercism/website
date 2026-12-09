# Finds the Exercism user for each Discourse user. Discourse signs people in
# with Exercism, so each Discourse user who signed in has their Exercism user
# id as the external id of their single sign-on record. Discourse's system
# user becomes ours. A Discourse user with no Exercism account, or whose
# account has been deleted, has none (nil).
class Conversation::DiscourseImport::UserMap
  def initialize(source)
    @source = source
    @user_ids = {}
  end

  # Looks up many users at once.
  def load(discourse_user_ids)
    missing = discourse_user_ids.compact.uniq - user_ids.keys
    return if missing.empty?

    external_ids = source.exercism_user_ids(missing).transform_values(&:to_i)
    existing = User.where(id: external_ids.values).pluck(:id).to_set
    missing.each do |id|
      user_ids[id] = exercism_user_id(id, external_ids[id], existing)
    end
  end

  def [](discourse_user_id)
    return nil if discourse_user_id.nil?

    load([discourse_user_id])
    user_ids.fetch(discourse_user_id)
  end

  private
  attr_reader :source, :user_ids

  def exercism_user_id(discourse_user_id, external_id, existing)
    return User::SYSTEM_USER_ID if discourse_user_id == Conversation::DiscourseImport::DISCOURSE_SYSTEM_USER_ID

    external_id if existing.include?(external_id)
  end
end
