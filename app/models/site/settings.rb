# Settings that apply to the whole site, kept in a single row.
# Admins change them at /admin/site_settings.
class Site::Settings < ApplicationRecord
  CACHE_KEY = "site/settings/2".freeze
  CACHED_ATTRIBUTES = %w[maintenance_banner_enabled maintenance_banner_minutes forum_enabled messages_enabled].freeze

  validates :maintenance_banner_minutes, numericality: { only_integer: true, greater_than: 0 }

  # The site header, and every forum and messages request, read these, so they
  # are cached until the settings next change.
  after_commit { Rails.cache.delete(CACHE_KEY) }

  def self.instance = first || create!

  def self.maintenance_banner_enabled? = cached[:maintenance_banner_enabled]
  def self.maintenance_banner_minutes = cached[:maintenance_banner_minutes]

  # The forum and private messages open to everyone once these are on. Until
  # then only admins can use them (see Forum.available_to? and
  # Conversation.available_to?), so they can be checked in production.
  def self.forum_enabled? = cached[:forum_enabled]
  def self.messages_enabled? = cached[:messages_enabled]

  def self.cached
    Rails.cache.fetch(CACHE_KEY, expires_in: 1.day) do
      instance.attributes.slice(*CACHED_ATTRIBUTES).symbolize_keys
    end
  end
  private_class_method :cached
end
