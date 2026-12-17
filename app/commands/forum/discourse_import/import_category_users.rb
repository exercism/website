class Forum::DiscourseImport::ImportCategoryUsers
  include Mandate

  initialize_with :source, :users, :categories, output: nil

  def call
    last_id = 0
    loop do
      rows = source.category_users_after(last_id, Forum::DiscourseImport::CATEGORY_USERS_BATCH_SIZE)
      break if rows.empty?

      import_batch(rows)
      last_id = rows.last[:id]
      log "Category users up to #{last_id}: #{stats[:category_watches_imported]} watches"
    end
    stats
  end

  private
  def import_batch(rows)
    users.load(rows.pluck(:user_id))
    watches = rows.filter_map do |row|
      case row[:notification_level]
      when Forum::DiscourseImport::MUTED_LEVEL then count(:category_mutes_left_out)
      else watch_row(row)
      end
    end
    watches = watches.uniq { |watch| watch.values_at(:user_id, :category) }
    return if watches.empty?

    stats[:category_watches_imported] += Forum::CategoryWatch.insert_all(watches,
      unique_by: :index_forum_category_watches_on_user_id_and_list).length
  end

  def watch_row(row)
    user_id = users[row[:user_id]]
    category = destination(row[:category_id])
    return count(:category_watches_left_out) if category.nil? || SKIPPED_USER_IDS.include?(user_id)

    { user_id:, category: category.key }
  end

  memoize
  def destinations = {}

  def destination(discourse_category_id)
    return destinations[discourse_category_id] if destinations.key?(discourse_category_id)

    destinations[discourse_category_id] = find_destination(categories.dig(discourse_category_id, :path))
  end

  def find_destination(path)
    return if path.nil? || Forum::DiscourseImport::CATEGORY_WATCHES_LEFT_OUT.include?(path)
    return if Forum::DiscourseImport.track_category?(path)

    destination = Forum::DiscourseImport::DetermineDestinationKey.(path)
    Forum::Category.find_by(key: destination) if destination.is_a?(String)
  end

  # Returns nil, so that filter_map leaves the row out.
  def count(key)
    stats[key] += 1
    nil
  end

  memoize
  def stats
    {
      category_watches_imported: 0, category_watches_left_out: 0,
      category_mutes_left_out: 0
    }
  end

  def log(message) = output&.puts(message)

  SKIPPED_USER_IDS = [User::GHOST_USER_ID, User::SYSTEM_USER_ID].freeze
  private_constant :SKIPPED_USER_IDS
end
