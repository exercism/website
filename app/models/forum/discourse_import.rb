module Forum::DiscourseImport
  class UnmappedCategoriesError < RuntimeError; end
  class ForumInUseError < RuntimeError; end
  class UploadLeftOutError < RuntimeError; end
  class MissingNotificationsError < RuntimeError; end

  TOPIC_MAP_PATH = Rails.root.join("db", "data", "forum_discourse_topic_map.jsonl").freeze

  CATEGORIES = {
    "exercism" => "building",
    "exercism/announcements" => "announcements",
    "exercism/site-updates" => "announcements",
    "exercism/bugs-and-features" => "support_other",
    "exercism/building-exercism" => "building",
    "exercism/forum" => "building",
    "exercism/48in24" => "building",
    "exercism/exercism-chat" => "building",
    "exercism/mentoring-chat" => "support_questions",
    "exercism/third-party-tools" => "building",
    "programming" => "programming",
    "support" => "support_other",
    "support/account-issues" => "support_account",
    "support/*" => "support_other",
    "social" => "off_topic",
    "uncategorized" => "off_topic",

    "exercism/i18n" => "support_translation",
    "i18n" => "support_translation",
    "i18n/*" => "support_translation",

    "bootcamp" => "bootcamp",
    "bootcamp/*" => "bootcamp",

    "oss-management" => nil,
    "staff" => nil
  }.freeze

  TRACK_CATEGORY_PARENT = "programming".freeze
  TRACK_CATEGORY_DESTINATION = "programming".freeze

  # Set this to a moderator-only category key to import private messages as threads there.
  PRIVATE_MESSAGES_CATEGORY = nil

  POST_MODERATION_STATUS = :skipped
  LEAVE_OUT_UNLISTED = true

  # Leave out Discourse's announcement that the forum was moving here.
  LEFT_OUT_TOPIC_IDS = [107_614].freeze

  DISCOURSE_SYSTEM_USER_ID = -1
  REGULAR_POST_TYPE = 1
  LIKE_ACTION_TYPE_ID = 2
  BATCH_SIZE = 100

  MUTED_LEVEL = 0
  WATCHING_LEVEL = 3

  TOPIC_USERS_BATCH_SIZE = 5_000

  WATCHING_FIRST_POST_LEVEL = 4

  CATEGORY_WATCHES_LEFT_OUT = %w[
    exercism exercism/48in24 exercism/exercism-chat exercism/mentoring-chat exercism/third-party-tools programming
  ].freeze

  DRAFTS_BATCH_SIZE = 1_000
  CATEGORY_USERS_BATCH_SIZE = 5_000

  NOTIFICATION_TYPES = {
    1 => :forum_mention, # mentioned
    3 => :forum_mention, # quoted
    2 => :forum_post, # replied
    9 => :forum_post, # posted
    17 => :forum_thread # watching first post
  }.freeze

  NOTIFICATIONS_BATCH_SIZE = 1_000

  NEW_TOPIC_DRAFT_KEY = /\Anew_topic(?:_\d+)?\z/
  REPLY_DRAFT_KEY = /\Atopic_(\d+)\z/

  IMAGE_TYPES = {
    "png" => "image/png",
    "jpg" => "image/jpeg",
    "jpeg" => "image/jpeg",
    "gif" => "image/gif",
    "webp" => "image/webp",
    "svg" => "image/svg+xml"
  }.freeze

  def self.translation_category?(discourse_path)
    Forum::DiscourseImport::DetermineDestinationKey.(discourse_path) == "support_translation"
  end

  def self.track_category?(discourse_path)
    parent, child = discourse_path.split("/", 2)
    child.present? && parent == TRACK_CATEGORY_PARENT
  end
end
