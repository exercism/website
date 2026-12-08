# The SQL conditions a post must meet to count in a search, for use on
# forum_posts: it isn't deleted or being checked by a moderator, it was written by the people asked for, it is
# an opening post or a reply if the search says so, it has images if the search
# says so, it was written in the period asked for, and (when there are words)
# it matches them. `user` is the person searching, for "@me", "in:likes" and
# "in:posted".
class Forum::Thread::BuildSearchPostConditions
  include Mandate

  initialize_with :search, user: nil

  # Markdown image syntax, or an <img> tag written in the post.
  IMAGE = '!\[[^]]*\]\(|<img[ />]'.freeze

  def call
    conditions = [
      "forum_posts.deleted_at IS NULL",
      sql("forum_posts.moderation_status <> ?", Forum::Post.moderation_statuses[:flagged])
    ]
    conditions << sql("forum_posts.user_id IN (?)", Forum::Thread::ResolveSearchUsers.(search.users, user)) if search.users.any?
    conditions << "forum_posts.number = 1" if search.scopes.include?(:first)
    conditions << "forum_posts.number > 1" if search.scopes.include?(:replies)
    conditions << sql("forum_posts.content_markdown ~* ?", IMAGE) if search.images
    conditions.concat(personal_conditions)
    conditions.concat(date_conditions)
    conditions << "forum_posts.search_vector @@ #{Forum.search_query_sql(search.terms)}" if search.terms.present?
    conditions
  end

  private
  def personal_conditions
    conditions = []
    conditions << (user ? sql("forum_posts.user_id = ?", user.id) : "FALSE") if search.personal.include?(:posted)
    if search.personal.include?(:likes)
      conditions << (user ? sql(
        "EXISTS (SELECT 1 FROM forum_likes WHERE forum_likes.post_id = forum_posts.id AND forum_likes.user_id = ?)", user.id
      ) : "FALSE")
    end
    conditions
  end

  def date_conditions
    conditions = []
    conditions << sql("forum_posts.created_at >= ?", search.after.beginning_of_day) if search.after
    conditions << sql("forum_posts.created_at < ?", search.before.beginning_of_day) if search.before
    conditions
  end

  def sql(template, *values) = ApplicationRecord.sanitize_sql_array([template, *values])
end
