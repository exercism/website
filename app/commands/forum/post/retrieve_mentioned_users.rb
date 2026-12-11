# The users mentioned in a post, in the order they are first mentioned.
# Forum::Post::RenderMentions has already marked each mention of a real user
# in the post's HTML with the mention class, leaving out mentions in code and
# links, so this reads them from there.
class Forum::Post::RetrieveMentionedUsers
  include Mandate

  initialize_with :post

  def call
    handles = Loofah.fragment(post.content_html.to_s).css(".mention").map { |node| node.text.delete_prefix("@").downcase }.uniq
    return [] if handles.empty?

    Forum::Post::RetrieveMentionableUsers.(handles).sort_by { |user| handles.index(user.handle.downcase) }
  end
end
