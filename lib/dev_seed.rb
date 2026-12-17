# Helpers shared by the development seeds (forum:seed_dev and messages:seed_dev).
module DevSeed
  PASSWORD = "password".freeze

  # The seeds give the records listed in FORUM_CHECKS.md fixed ids from here
  # up, so the list can link to them. Discourse's topic ids are far below it.
  FIRST_CHECK_ID = 900_001

  # Each seeded user signs in at /users/sign_in with this email and the
  # password "password".
  def self.email(handle) = "#{handle.downcase}@example.com"

  # Finds or creates a development user. Running a seed again sets their
  # roles, flags and moderation status back to the seed's, so a user put in
  # purgatory or disabled while checking starts afresh. data sets columns on
  # the user's data, such as bootcamp_attendee or insiders_status.
  def self.user!(handle, roles: [], data: {})
    user = User.find_by(handle:) || User.create!(handle:, email: email(handle), name: handle.titleize, password: PASSWORD)
    user.confirm unless user.confirmed_at
    user.update!(
      roles:,
      accepted_privacy_policy_at: user.accepted_privacy_policy_at || Time.current,
      accepted_terms_at: user.accepted_terms_at || Time.current
    )
    Moderation::RestoreContentByAuthor.(user) if user.disabled?
    user.update_column(:moderation_status, User.moderation_statuses[:none])
    user.data.update_columns({ bootcamp_attendee: false, insiders_status: User::Data.insiders_statuses[:unset] }.merge(data))
    user.reload
  end

  # The person who works through FORUM_CHECKS.md stays signed in as
  # themselves, so the seeds give them the threads, replies, readings and
  # conversations the checks need. TESTER=<handle> names them.
  def self.tester_handle = ENV.fetch("TESTER", "iHiD")

  # The tester, created as a new member if they aren't in this database.
  # An existing tester keeps their roles, because bin/forum-check-state sets
  # them for each check.
  def self.tester! = User.find_by(handle: tester_handle) || user!(tester_handle)

  # Seeding has the tester report posts and get messages from maintainers,
  # which a new member can't do, so they are a maintainer while it runs and
  # get their own roles back afterwards.
  def self.with_trusted_tester
    tester = tester!
    roles = tester.roles.to_a
    tester.update!(roles: (roles + [:maintainer]).uniq)
    yield tester.reload
  ensure
    tester&.reload&.update!(roles:) if roles
  end

  # The commands the seeds call queue jobs: Jev's checks, emails, and copying
  # other sites' images. Development's Sidekiq would run them, so Jev would
  # change the moderation states the seeds set up, and people would get
  # emails. The jobs are dropped instead, and the seeds do what they need
  # themselves.
  def self.without_background_jobs
    adapter = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = ActiveJob::QueueAdapters::TestAdapter.new
    yield
  ensure
    ActiveJob::Base.queue_adapter = adapter
  end

  # Creates a record with this id, by moving the table's id sequence just
  # before it.
  def self.with_id(model, id)
    set_sequence!(model, id)
    yield.tap do |record|
      raise "#{model.name} #{id} got the id #{record.id}" unless record.id == id
    end
  end

  # Moves the table's id sequence back to just after its highest id below the
  # fixed ids, so records created later don't take a fixed id.
  def self.reset_ids!(model)
    highest = model.where("id < ?", FIRST_CHECK_ID).maximum(:id).to_i
    set_sequence!(model, highest + 1)
  end

  # The next id the sequence gives will be next_id.
  def self.set_sequence!(model, next_id)
    model.connection.execute(
      "SELECT setval(pg_get_serial_sequence('#{model.table_name}', 'id'), #{next_id.to_i}, false)"
    )
  end
  private_class_method :set_sequence!
end
