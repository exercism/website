namespace :messages do
  desc "Replace the conversations of the development users made for FORUM_CHECKS.md (development only)"
  task seed_dev: :environment do
    raise 'messages:seed_dev only runs in development' unless Rails.env.development?

    require Rails.root.join('lib', 'messages_dev_seed').to_s
    Site::Settings.instance.update!(messages_enabled: true)
    puts MessagesDevSeed.new.run
  end

  desc "Re-render every private message's HTML from its markdown, for example after the rendering rules change"
  task rerender: :environment do
    count = 0
    Conversation::Message.find_each do |message|
      message.render_content_html!
      count += 1
    end
    puts "Re-rendered #{count} messages."
  end

  # The database is a copy of Discourse's Postgres database (restored from a
  # backup or a snapshot), and the directory is a copy of Discourse's uploads
  # folder, the one that holds "default". The connection is read-only, so the
  # copy is never changed. It can run again, and only adds what is new.
  desc "Import the old Discourse forum's private messages as conversations"
  task :import_discourse, %i[database_url uploads_directory] => :environment do |_, args|
    connection = PG.connect(args.fetch(:database_url))
    connection.exec("SET default_transaction_read_only = on")

    stats = Conversation::DiscourseImport::Run.(
      Conversation::DiscourseImport::Source.new(connection),
      args.fetch(:uploads_directory),
      output: $stdout
    )
    puts "Done: #{stats.except(:failures).to_json}"
    stats[:failures].each { |failure| puts "Failed topics #{failure[:topic_ids].join(', ')}: #{failure[:error]}" }
  ensure
    connection&.close
  end
end
