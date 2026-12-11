namespace :forum do
  desc "Replace the forum's data with sample threads and posts (development only)"
  task seed_dev: :environment do
    raise 'forum:seed_dev only runs in development' unless Rails.env.development?

    require Rails.root.join('lib', 'forum_dev_seed').to_s
    Site::Settings.instance.update!(forum_enabled: true)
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

  # The database is a copy of Discourse's Postgres database (restored from a
  # backup or a snapshot), and the directory is a copy of Discourse's uploads
  # folder, the one that holds "default". The scores file holds each old
  # topic's reputation (see Forum::DiscourseImport::ReputationScores). Pass
  # "force" fourth to import every topic again. The connection is read-only,
  # so the copy is never changed.
  desc "Import the old Discourse forum. It can run again, and picks up where it stopped"
  task :import_discourse, %i[database_url uploads_directory reputation_scores force] => :environment do |_, args|
    connection = PG.connect(args.fetch(:database_url))
    connection.exec("SET default_transaction_read_only = on")

    stats = Forum::DiscourseImport::Run.(
      Forum::DiscourseImport::Source.new(connection),
      args.fetch(:uploads_directory),
      reputation_scores_path: args.fetch(:reputation_scores),
      force: args[:force] == "force",
      output: $stdout
    )
    puts "Done: #{stats.except(:failures).to_json}"
    stats[:failures].each { |failure| puts "Failed topic #{failure[:topic_id]}: #{failure[:error]}" }
  ensure
    connection&.close
  end

  # Adds a watch for each topic someone tracked or watched on Discourse, if
  # they have no watch or mute for its thread here. It changes nothing else,
  # so it can run on a forum that is already in use, and run again safely.
  desc "Add the watches for the Discourse topics people tracked or watched, to a forum that was already imported"
  task :import_discourse_watches, %i[database_url] => :environment do |_, args|
    connection = PG.connect(args.fetch(:database_url))
    connection.exec("SET default_transaction_read_only = on")

    source = Forum::DiscourseImport::Source.new(connection)
    stats = Forum::DiscourseImport::ImportTopicUsers.(
      source, Forum::DiscourseImport::UserMap.new(source), missing_watches_only: true, output: $stdout
    )
    puts "Done: #{stats[:watches_imported]} watches added"
  ensure
    connection&.close
  end
end
