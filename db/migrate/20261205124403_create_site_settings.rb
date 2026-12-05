class CreateSiteSettings < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    create_table :site_settings do |t|
      t.boolean :maintenance_banner_enabled, default: false, null: false
      t.integer :maintenance_banner_minutes, default: 5, null: false

      t.timestamps
    end
  end
end
