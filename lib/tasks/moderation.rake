namespace :moderation do
  # Copies the old disabled_at and shadow_banned_at columns into moderation_status.
  # It selects ids first and updates by primary key, so it never scans the users table
  # with an UPDATE. Run it once after the moderation_status column exists.
  desc "Backfill users.moderation_status from disabled_at and shadow_banned_at"
  task backfill_status: :environment do
    disabled_ids = User.where.not(disabled_at: nil).pluck(:id)
    shadow_banned_ids = User.where.not(shadow_banned_at: nil).pluck(:id) - disabled_ids

    { disabled: disabled_ids, shadow_banned: shadow_banned_ids }.each do |status, all_ids|
      all_ids.each_slice(500) { |ids| User.where(id: ids).update_all(moderation_status: User.moderation_statuses.fetch(status.to_s)) }
    end

    puts "Disabled: #{disabled_ids.size}, shadow banned: #{shadow_banned_ids.size}"
  end
end
