class Forum::Post::RetrieveMentionedUsers
  include Mandate

  initialize_with :post

  def call
    handles = Loofah.fragment(post.content_html.to_s).css(".mention").map { |node| node.text.delete_prefix("@").downcase }.uniq
    return [] if handles.empty?

    Forum::Post::RetrieveMentionableUsers.(handles).sort_by { |user| handles.index(user.handle.downcase) }
  end
end
