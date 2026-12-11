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
    @handles = {}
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

  # The handle today of each Discourse username's Exercism user, as
  # { "alice" => "alice-new" }, with lowercased usernames as keys. A username
  # that isn't a Discourse user, or whose user became the ghost or the system
  # user, isn't in it.
  def handles(usernames)
    wanted = usernames.map(&:downcase).uniq
    missing = wanted - @handles.keys
    look_up_handles(missing) if missing.any?
    @handles.slice(*wanted).compact
  end

  private
  attr_reader :source, :user_ids

  def look_up_handles(usernames)
    discourse_ids = source.user_ids_by_username(usernames)
    load(discourse_ids.values)
    exercism_ids = discourse_ids.transform_values { |id| user_ids[id] }.
      reject { |_, id| id.nil? || id == User::GHOST_USER_ID || id == User::SYSTEM_USER_ID }
    current = User.where(id: exercism_ids.values).pluck(:id, :handle).to_h
    usernames.each { |username| @handles[username] = current[exercism_ids[username]] }
  end

  def exercism_user_id(discourse_user_id, external_id, existing)
    return User::SYSTEM_USER_ID if discourse_user_id == Forum::DiscourseImport::DISCOURSE_SYSTEM_USER_ID
    return external_id if existing.include?(external_id)

    User::GHOST_USER_ID
  end
end
