# The base class for the forum's pages (pages/Forum). Every page gets the
# viewer, and the new-thread composer's data when it asks for new_thread.
#
# A page's canonical URL is its path without the query string, so ?page= and
# ?order= don't make duplicates. A thread's pages of posts each have their own
# (see Inertia::Forum::Thread). The interface is translated and the posts
# aren't, so every locale's copy of a page names the English URL as canonical
# (see english_canonical in Inertia::Page).
class Inertia::Forum::Page < Inertia::Page
  canonical_url { "#{helpers.request.base_url}#{helpers.request.path}" }
  english_canonical

  def initialize(user)
    super()

    @user = user
  end

  def props
    {
      viewer: ::Forum::SerializeViewer.(user),
      new_thread: optional { new_thread_props }
    }
  end

  # Each page names itself, and the title adds the site's name.
  def title = t("forum.title", heading:)

  private
  attr_reader :user

  # Signed-out visitors' pages are cached, so only a signed-in user's page stays
  # up to date.
  def live(*, &) = user ? super : computed(&)

  # What the composer needs to write a new thread.
  def new_thread_props
    {
      categories: computed do
        ::Forum::SerializeCategories.(::Forum::Category.visible_to(user).select { |c| c.accepts_threads_from?(user) })
      end,
      draft: computed { ::Forum::SerializeDraft.(::Forum::Draft.find_by(user:, key: ::Forum::Draft::NEW_THREAD_KEY)) }
    }
  end

  def visible_categories = ::Forum::SerializeCategories.(::Forum::Category.visible_to(user))
end
