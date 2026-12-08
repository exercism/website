# The base class for the forum's pages (pages/Forum). Every page gets the
# viewer, and the new-thread composer's data when it asks for new_thread.
#
# The forum is in English only, so its routes have no locale. A page's
# canonical URL is its path without the query string, so ?page= and ?order=
# don't make duplicates.
class Inertia::Forum::Page < Inertia::Page
  canonical_url { "#{helpers.request.base_url}#{helpers.request.path}" }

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
  def title = "#{heading} | Exercism"

  private
  attr_reader :user

  # What the composer needs to write a new thread.
  def new_thread_props
    {
      categories: computed do
        ::Forum::SerializeCategories.(::Forum::Category.visible_to(user).select { |c| c.accepts_threads_from?(user) })
      end,
      tracks: computed { serialize_tracks },
      draft: computed { ::Forum::SerializeDraft.(::Forum::Draft.find_by(user:, key: ::Forum::Draft::NEW_THREAD_KEY)) }
    }
  end

  def visible_categories = ::Forum::SerializeCategories.(::Forum::Category.visible_to(user))
  def serialize_tracks = ::Forum::SerializeTracks.(Track.active.order(:title))
end
