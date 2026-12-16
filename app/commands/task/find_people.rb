# exercism-agent names each person by their website handle or by their GitHub
# username, as in [{ handle: "iHiD" }, { github_username: "ErikSchierboom" }].
class Task::FindPeople
  include Mandate

  initialize_with :people

  def call
    raise Task::UnknownPeopleError, unknown if unknown.any?

    (by_handle.values + by_github_username.values).uniq
  end

  private
  memoize
  def unknown
    handles.reject { |handle| by_handle.key?(handle.downcase) } +
      github_usernames.reject { |username| by_github_username.key?(username.downcase) }
  end

  memoize
  def by_handle = User.where(handle: handles).index_by { |user| user.handle.downcase }

  memoize
  def by_github_username
    User.with_data.includes(:data).where(data: { github_username: github_usernames }).
      index_by { |user| user.data.github_username.downcase }
  end

  def handles = names(:handle)
  def github_usernames = names(:github_username)
  def names(key) = people.filter_map { |person| person[key].presence&.to_s }.uniq
end
