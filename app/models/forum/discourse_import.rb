# Imports the old Discourse forum (forum.exercism.org) into this forum.
# `bin/rails "forum:import_discourse[<database url>,<uploads directory>]"`
# runs it (see Forum::DiscourseImport::Run), and docs/context/forum.md
# describes it. The settings below hold the choices that are still open, so
# that changing one is a one-line edit followed by a run with `force`.
module Forum::DiscourseImport
  class UnmappedCategoriesError < RuntimeError; end
  class ThreadIdTakenError < RuntimeError; end
  class UploadLeftOutError < RuntimeError; end

  # Where each Discourse category's topics go, by the Discourse category's
  # path ("parent/child"). "parent/*" covers every subcategory of a parent
  # that isn't listed by its own path. A value is one of our category paths
  # (see Forum::Category::CreateDefaults). nil leaves the category's topics
  # out. A Discourse category missing from this list stops the import before
  # it starts, so that nothing lands in the wrong place.
  #
  # Topics in programming/<track slug> go to "Using Exercism" with that track
  # (see TRACK_CATEGORY_PARENT).
  CATEGORIES = {
    "exercism" => "using-exercism",
    "exercism/announcements" => "announcements-and-behind-the-scenes",
    "exercism/site-updates" => "announcements-and-behind-the-scenes",
    "exercism/bugs-and-features" => "bugs-and-problems",
    "exercism/building-exercism" => "building-exercism",
    "exercism/forum" => "building-exercism/website",
    "exercism/48in24" => "using-exercism",
    "exercism/exercism-chat" => "using-exercism",
    "exercism/mentoring-chat" => "using-exercism",
    "exercism/third-party-tools" => "using-exercism",
    "programming" => "using-exercism",
    "support" => "bugs-and-problems",
    "support/*" => "bugs-and-problems",
    "social" => "off-topic",
    "uncategorized" => "off-topic",

    # Open: how translation maps. Our forum has one Translation area and no
    # locale on a thread, so every locale's topics go there for now.
    "exercism/i18n" => "building-exercism/translation",
    "i18n" => "building-exercism/translation",
    "i18n/*" => "building-exercism/translation",

    # Every bootcamp category goes into our one Bootcamp category, which only
    # the bootcamp's attendees, its mentors and moderators can see.
    "bootcamp" => "bootcamp",
    "bootcamp/*" => "bootcamp",

    # Open: the other private categories. These stay out.
    "oss-management" => nil,
    "staff" => nil
  }.freeze

  # A topic in programming/<slug> is about the track with that slug.
  TRACK_CATEGORY_PARENT = "programming".freeze
  TRACK_CATEGORY_DESTINATION = "using-exercism".freeze

  # A topic in Building Exercism with one of these tags goes to that area.
  BUILDING_AREA_TAGS = {
    "problem-specs" => "building-exercism/problem-specifications",
    "i18n" => "building-exercism/translation",
    "translation" => "building-exercism/translation"
  }.freeze

  # Open: private messages. Our forum has no private messages, so they are
  # left out. To import them, set this to one of our category paths (a
  # staff-only one), and every private message becomes a thread there.
  PRIVATE_MESSAGES_CATEGORY = nil

  # Open: whether imported posts count as approved by moderation. If forum
  # posts have a moderation_status column, imported posts get this status.
  # Moderatable's :skipped means "the post existed before moderation".
  POST_MODERATION_STATUS = :skipped

  # A Discourse topic hidden from the lists (unlisted, usually after flags) is
  # imported as deleted, so only moderators see it.
  IMPORT_UNLISTED_AS_DELETED = true

  # Discourse's own accounts. Its system user's posts become posts by our
  # system user. Everyone else without an Exercism account, and every
  # Exercism account that no longer exists, becomes the ghost user, as when
  # a user deletes their account.
  DISCOURSE_SYSTEM_USER_ID = -1

  # The Discourse post types we import. 1 is a normal post. 2 (moderator
  # action), 3 (small action, such as "closed this topic") and 4 (whisper,
  # seen only by staff) are left out.
  REGULAR_POST_TYPE = 1

  # post_actions.post_action_type_id for a like.
  LIKE_ACTION_TYPE_ID = 2

  # How many topics each batch reads from Discourse.
  BATCH_SIZE = 100

  # topic_users.notification_level. Watching (3) becomes a watch and muted (0)
  # becomes a mute. Tracking (2) and regular (1) become nothing: neither
  # sends a notification for each new post, and a thread with no watch row
  # is how our forum treats both.
  MUTED_LEVEL = 0
  WATCHING_LEVEL = 3

  # How many topic_users rows each batch reads from Discourse.
  TOPIC_USERS_BATCH_SIZE = 5_000

  # category_users.notification_level and tag_users.notification_level use the
  # levels above, and one more: watching first post (4) tells someone about
  # each new topic, but not its replies. Our category watches tell people about
  # every post, so only watching (3) becomes a category watch. Our forum has no
  # category mutes and no tags, so the import counts the rest and reports them.
  WATCHING_FIRST_POST_LEVEL = 4

  # Watches on these Discourse categories aren't brought over, because their
  # topics go into a much broader category here, and watching that would send
  # people far more than they asked for. Watches on the track categories
  # (programming/<track>) stay out for the same reason.
  CATEGORY_WATCHES_LEFT_OUT = %w[
    exercism exercism/48in24 exercism/exercism-chat exercism/mentoring-chat exercism/third-party-tools programming
  ].freeze

  # How many drafts and category_users rows each batch reads from Discourse.
  DRAFTS_BATCH_SIZE = 1_000
  CATEGORY_USERS_BATCH_SIZE = 5_000

  # Discourse's draft keys: "new_topic" (or "new_topic_<n>" since Discourse
  # allowed several) for a new topic, and "topic_<id>" for a reply. Drafts of
  # private messages are left out, as the messages are.
  NEW_TOPIC_DRAFT_KEY = /\Anew_topic(?:_\d+)?\z/
  REPLY_DRAFT_KEY = /\Atopic_(\d+)\z/

  # Uploads that aren't images become attachments: a link that downloads the
  # file. Discourse took only the types its admins allowed, so these are the
  # types worth keeping. Any other type stays as its name, and the import
  # reports how many of each it left out. Forum::Upload says how they are
  # served.
  ATTACHMENT_TYPES = {
    "pdf" => "application/pdf",
    "txt" => "text/plain",
    "log" => "text/plain",
    "md" => "text/markdown",
    "csv" => "text/csv",
    "json" => "application/json",
    "zip" => "application/zip",
    "gz" => "application/gzip",
    "tgz" => "application/gzip",
    "tar" => "application/x-tar",
    "mp4" => "video/mp4",
    "webm" => "video/webm",
    "mov" => "video/quicktime",
    "mp3" => "audio/mpeg",
    "heic" => "image/heic",
    "avif" => "image/avif"
  }.freeze

  # Our category path for a Discourse category path, nil if its topics stay
  # out, or :unmapped if CATEGORIES doesn't say.
  def self.destination_path(discourse_path)
    return CATEGORIES[discourse_path] if CATEGORIES.key?(discourse_path)
    return TRACK_CATEGORY_DESTINATION if track_category?(discourse_path)

    wildcard = "#{discourse_path.split('/').first}/*"
    return CATEGORIES[wildcard] if discourse_path.include?("/") && CATEGORIES.key?(wildcard)

    :unmapped
  end

  def self.track_category?(discourse_path)
    parent, child = discourse_path.split("/", 2)
    child.present? && parent == TRACK_CATEGORY_PARENT
  end
end
