class AddLaunchFlagsToSiteSettings < ActiveRecord::Migration[7.2]
  def up
    return if Rails.env.production?

    change_table :site_settings, bulk: true do |t|
      t.boolean :forum_enabled, default: false, null: false
      t.boolean :messages_enabled, default: false, null: false
    end

    # Development databases carry on with the forum and messages open, as
    # they were before these flags.
    execute "UPDATE site_settings SET forum_enabled = true, messages_enabled = true" if Rails.env.development?
  end

  def down
    return if Rails.env.production?

    change_table :site_settings, bulk: true do |t|
      t.remove :forum_enabled, :messages_enabled
    end
  end
end
