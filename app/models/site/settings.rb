# Settings that apply to the whole site, kept in a single row.
# Admins change them at /admin/site_settings.
class Site::Settings < ApplicationRecord
  CACHE_KEY = "site/settings".freeze

  validates :maintenance_banner_minutes, numericality: { only_integer: true, greater_than: 0 }

  # The site header reads these on every signed-in page, so they are cached
  # until the settings next change.
  after_commit { Rails.cache.delete(CACHE_KEY) }

  def self.instance = first || create!

  def self.maintenance_banner_enabled? = cached[:maintenance_banner_enabled]
  def self.maintenance_banner_minutes = cached[:maintenance_banner_minutes]

  def self.cached
    Rails.cache.fetch(CACHE_KEY, expires_in: 1.day) do
      instance.attributes.slice("maintenance_banner_enabled", "maintenance_banner_minutes").symbolize_keys
    end
  end
  private_class_method :cached
end
