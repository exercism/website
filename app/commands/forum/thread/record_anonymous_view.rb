class Forum::Thread::RecordAnonymousView
  include Mandate

  initialize_with :thread, :ip_address

  def call
    view = Forum::ThreadAnonymousView.create_or_find_by!(thread:, visitor_hash:)
    return unless view.previously_new_record?

    Forum::Thread.where(id: thread.id).update_all("views_count = views_count + 1")
  end

  private
  def visitor_hash = Digest::SHA256.hexdigest("#{Forum::ANONYMOUS_VIEW_SALT}#{ip_address}")
end
