namespace :forum do
  desc "Replace the forum's data with sample threads and posts (development only)"
  task seed_dev: :environment do
    raise 'forum:seed_dev only runs in development' unless Rails.env.development?

    require Rails.root.join('lib', 'forum_dev_seed').to_s
    puts ForumDevSeed.new.run
  end

  desc "Work out every forum thread's last poster and participants again, for threads made before they were stored"
  task update_posters: :environment do
    Forum::Thread.find_each { |thread| Forum::Thread::UpdatePosters.(thread) }
  end

  desc "Re-render every forum post's HTML from its markdown, for example after the rendering rules change"
  task rerender_posts: :environment do
    count = 0
    Forum::Post.find_each do |post|
      post.render_content_html!
      count += 1
    end
    puts "Re-rendered #{count} posts."
  end

  desc "Record which uploads each forum post and draft shows. Uploads that nothing shows are deleted a day later."
  task update_upload_references: :environment do
    Forum::Post.find_each(&:update_upload_references)
    Forum::Draft.find_each(&:update_upload_references)
    puts "Recorded the uploads of #{Forum::Post.count} posts and #{Forum::Draft.count} drafts."
  end
end
