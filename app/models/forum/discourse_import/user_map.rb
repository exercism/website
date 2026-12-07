# Finds the Exercism user for each Discourse user. Discourse signs people in
# with Exercism, so each Discourse user who signed in has their Exercism user
# id as the external id of their single sign-on record. Discourse's system
# user becomes ours. Everyone else becomes the ghost user, as when a user
# deletes their account: Discourse's bot, users from before single sign-on,
# users deleted on Discourse, and Exercism accounts that have been deleted.
class Forum::DiscourseImport::UserMap
  def initialize(source)
    @source = source
    @user_ids = {}
  end

  # Looks up many users at once, so that a batch of topics costs two queries.
  def load(discourse_user_ids)
    missing = discourse_user_ids.compact.uniq - user_ids.keys
    return if missing.empty?

    external_ids = source.exercism_user_ids(missing).transform_values(&:to_i)
    existing = User.where(id: external_ids.values).pluck(:id).to_set
    missing.each do |id|
      user_ids[id] = exercism_user_id(id, external_ids[id], existing)
    end
  end

  # The Exercism user id for a Discourse user id. A post whose Discourse
  # user was deleted has no user id, and goes to the ghost user.
  def [](discourse_user_id)
    return User::GHOST_USER_ID if discourse_user_id.nil?

    load([discourse_user_id])
    user_ids.fetch(discourse_user_id)
  end

  def ghost?(discourse_user_id) = self[discourse_user_id] == User::GHOST_USER_ID

  private
  attr_reader :source, :user_ids

  def exercism_user_id(discourse_user_id, external_id, existing)
    return User::SYSTEM_USER_ID if discourse_user_id == Forum::DiscourseImport::DISCOURSE_SYSTEM_USER_ID
    return external_id if existing.include?(external_id)

    User::GHOST_USER_ID
  end
end
