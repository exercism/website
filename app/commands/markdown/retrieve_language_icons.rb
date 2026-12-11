# The icon and name of each active track, by slug, for the :lang-<slug>:
# shortcodes (see Markdown::ReplaceShortcodes). Every post renders with it, so
# it is cached, and a track's save clears the cache.
class Markdown::RetrieveLanguageIcons
  include Mandate

  CACHE_KEY = "markdown:language_icons".freeze

  def self.reset! = Rails.cache.delete(CACHE_KEY)

  def call
    # The hour lets a newly drawn icon replace the fallback.
    Rails.cache.fetch(CACHE_KEY, expires_in: 1.hour) do
      Track.active.to_h { |track| [track.slug, { title: track.title, icon_url: track.icon_url }] }
    end
  end
end
