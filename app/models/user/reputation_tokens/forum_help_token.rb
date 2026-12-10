class User::ReputationTokens::ForumHelpToken < User::ReputationToken
  params :thread
  category :mentoring
  reason :helped_on_forum
  levels %i[positive significant solved]
  values({ positive: 1, significant: 3, solved: 5 })

  before_validation on: :create do
    self.track = thread.track unless track
    self.earned_on = Time.current unless earned_on
  end

  def guard_params = "ForumThread##{thread.id}"

  def internal_url
    Exercism::Routes.forum_thread_url(thread.slug, thread)
  end

  def icon_name = "forum"
end
