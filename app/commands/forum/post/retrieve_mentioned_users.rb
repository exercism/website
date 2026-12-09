# The users mentioned in a post. Forum::Post::RenderMentions has already
# marked each mention of a real user in the post's HTML with the mention class,
# leaving out mentions in code and links, so this reads them from there.
class Forum::Post::RetrieveMentionedUsers
  include Mandate

  initialize_with :post

  def call
    handles = Loofah.fragment(post.content_html.to_s).css(".mention").map { |node| node.text.delete_prefix("@") }
    return User.none if handles.empty?

    Forum::Post::RetrieveMentionableUsers.(handles)
  end
end
