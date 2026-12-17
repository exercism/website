# Each result is a thread, with the post that best matched the query and a
# plain-text excerpt from it.
class Forum::SerializeSearchResults
  include Mandate

  initialize_with :threads, :matches, user: nil

  def call
    authors = Forum::Thread::RetrieveParticipants.(threads).transform_values { |user| Forum::SerializeAuthor.(user) }
    threads.map do |thread|
      post = matches[thread.id]
      {
        thread: Forum::SerializeThreadSummary.(thread, authors:),
        post: post && readable?(post) ? serialize_post(post) : nil
      }
    end
  end

  private
  def serialize_post(post)
    {
      id: post.id,
      number: post.number,
      excerpt: Forum::Post::Excerpt.(post)
    }
  end

  # A thread can match on its title while the person searching can't read its
  # opening post, such as one being checked by moderators. Then the result has
  # no excerpt.
  def readable?(post) = !post.deleted? && post.moderation_visibility_for(user) == Moderatable::VISIBLE
end
