# Each result is a thread, with the post that best matched the query and a
# plain-text excerpt from it.
class Forum::SerializeSearchResults
  include Mandate

  initialize_with :threads, :matches

  def call
    users = Forum::Thread.participants_by_id(threads)
    threads.map do |thread|
      post = matches[thread.id]
      {
        thread: Forum::SerializeThreadSummary.(thread, users:),
        post: post && {
          id: post.id,
          number: post.number,
          excerpt: Forum::Post::Excerpt.(post)
        }
      }
    end
  end
end
