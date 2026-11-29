namespace :forum do
  desc "Replace the forum's data with sample categories, threads and posts (development only)"
  task seed_dev: :environment do
    unless Rails.env.development?
      raise 'forum:seed_dev only runs in development'
    end

    require Rails.root.join('lib', 'forum_dev_seed').to_s
    puts ForumDevSeed.new.run
  end
end
