namespace :tasks do
  desc "Mark every open issue and pull request in the org's public repos for exercism-agent to sort into tasks (run once)"
  task backfill: :environment do
    counts = Task::MarkOpenGithubItemsPending.()
    puts "Marked #{counts[:issues]} issues and #{counts[:pull_requests]} pull requests."
  end
end
