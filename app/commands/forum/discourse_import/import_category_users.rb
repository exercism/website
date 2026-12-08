# Brings across the categories people watched on Discourse, from its
# category_users, as rows in forum_category_watches. Watching (3) becomes a
# watch on the category the topics went to. Watches on Discourse categories
# that went into a much broader category here stay out (see
# Forum::DiscourseImport::CATEGORY_WATCHES_LEFT_OUT), as do watches on
# categories that weren't imported, and watches by people who became the ghost
# or system user.
#
# Our forum has no category mutes and no "new topics only" watch, so this
# counts Discourse's mutes (0) and "watching first post" (4) rows and reports
# them.
#
# It can run again at any time, and a watch someone already has is left as
# it is. A watch someone stopped here comes back if the import runs again,
# because stopping deletes the row.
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
      when Forum::DiscourseImport::WATCHING_FIRST_POST_LEVEL then count(:category_first_post_watches_left_out)
      else watch_row(row)
      end
    end
    watches = watches.uniq { |watch| watch.values_at(:user_id, :category_id) }
    return if watches.empty?

    stats[:category_watches_imported] += Forum::CategoryWatch.insert_all(watches, unique_by: %i[user_id category_id]).length
  end

  def watch_row(row)
    user_id = users[row[:user_id]]
    category = destination(row[:category_id])
    return count(:category_watches_left_out) if category.nil? || SKIPPED_USER_IDS.include?(user_id)

    { user_id:, category_id: category.id }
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

    destination = Forum::DiscourseImport.destination_path(path)
    Forum::Category.from_path(destination) if destination.is_a?(String)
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
      category_mutes_left_out: 0, category_first_post_watches_left_out: 0
    }
  end

  def log(message) = output&.puts(message)

  SKIPPED_USER_IDS = [User::GHOST_USER_ID, User::SYSTEM_USER_ID].freeze
  private_constant :SKIPPED_USER_IDS
end
