class User::ReputationTokens::ForumHelpToken < User::ReputationToken
  params :thread_id, :thread_slug
  category :mentoring
  reason :helped_on_forum
  levels %i[positive significant solved]
  values({ positive: 1, significant: 3, solved: 5 })

  # The token stays when its thread is deleted, so it keeps the thread's id and
  # slug, and no reference to the thread that would fail to load.
  def params=(hash)
    if (thread = hash[:thread])
      @thread = thread
      hash = hash.except(:thread).merge(thread_id: thread.id, thread_slug: thread.slug)
    end
    super(hash)
  end

  before_validation on: :create do
    self.track = @thread&.track unless track
    self.earned_on = Time.current unless earned_on
  end

  def guard_params = "ForumThread##{thread_id}"

  # A deleted thread has no page to link to. Forum::Thread::Delete clears the
  # cached copies, so they are built again without the link.
  def internal_url
    return unless Forum::Thread.exists?(thread_id)

    Exercism::Routes.forum_thread_url(thread_slug, thread_id)
  end

  def icon_name = "forum"
end
