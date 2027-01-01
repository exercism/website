class Forum::Thread::ResolveSearchUsers
  include Mandate

  initialize_with :handles, :user

  def call
    others = handles.reject { |handle| handle.casecmp?("me") }
    ids = User.where(handle: others).pluck(:id)
    ids << user.id if user && handles.any? { |handle| handle.casecmp?("me") }
    ids
  end
end
