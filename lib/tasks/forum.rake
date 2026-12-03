namespace :forum do
  desc "Replace the forum's data with sample categories, threads and posts (development only)"
  task seed_dev: :environment do
    unless Rails.env.development?
      raise 'forum:seed_dev only runs in development'
    end

    require Rails.root.join('lib', 'forum_dev_seed').to_s
    puts ForumDevSeed.new.run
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
end
