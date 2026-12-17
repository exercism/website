namespace :moderation do
  desc "Hide everything written by users who were disabled before disabling moved their content to " \
       "the author_disabled status. It can run again, and skips what is already hidden."
  task hide_disabled_users_content: :environment do
    User.where(moderation_status: :disabled).find_each do |user|
      Moderation::HideContentByAuthor.(user)
      Forum::Post::HandleAuthorModerationStatusChange.(user, from: :disabled)
    end
    puts "Hid the content of #{User.where(moderation_status: :disabled).count} disabled users."
  end
end
