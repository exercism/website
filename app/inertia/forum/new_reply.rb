# The page with the composer for a reply to a thread
# (pages/Forum/Posts/New.tsx). reply_to_number is the number of the post
# being answered, if any.
class Inertia::Forum::NewReply < Inertia::Forum::Page
  component "Forum/Posts/New"
  access :private

  def initialize(user, thread, reply_to_number:)
    super(user)

    @thread = thread
    @reply_to_number = reply_to_number
  end

  def props
    {
      **super,
      thread: ::Forum::SerializeThread.(thread),
      reply_to: reply_to && { id: reply_to.id, number: reply_to.number, handle: reply_to.user.handle },
      draft: ::Forum::SerializeDraft.(::Forum::Draft.find_by(user:, key: ::Forum::Draft.reply_key(thread)))
    }
  end

  private
  attr_reader :thread, :reply_to_number

  def heading = t("forum.posts.new.heading")

  memoize
  def reply_to
    return if reply_to_number.blank?

    thread.posts.shown_to_others.includes(:user).find_by(number: reply_to_number)
  end
end
