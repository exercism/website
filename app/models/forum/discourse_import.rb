# Imports the old Discourse forum (forum.exercism.org) into this forum.
# `bin/rails "forum:import_discourse[<database url>,<uploads directory>,<reputation scores>]"`
# runs it (see Forum::DiscourseImport::Run), and docs/context/forum.md
# describes it. The settings below hold the choices that are still open, so
# that changing one is a one-line edit followed by a run with `force`.
module Forum::DiscourseImport
  class UnmappedCategoriesError < RuntimeError; end
  class ForumInUseError < RuntimeError; end
  class UploadLeftOutError < RuntimeError; end
  class MissingNotificationsError < RuntimeError; end

  # Every public Discourse topic was sorted by hand into one of our categories,
  # with its track and exercise, by reading its title and opening post. This
  # file holds the result, one JSON object per line:
  #
  #   {"id":123,"category":"support_content","track":"ruby","exercise":"two-fer"}
  #
  # A topic in the map goes where the map says (see MapCategory). Topics that
  # aren't in it (newer topics, and the categories below that have a fixed
  # rule) go by CATEGORIES.
  TOPIC_MAP_PATH = Rails.root.join("db", "data", "forum_discourse_topic_map.jsonl").freeze

  # Where each Discourse category's topics go, if the topic isn't in the topic
  # map, by the Discourse category's path ("parent/child"). "parent/*" covers
  # every subcategory of a parent that isn't listed by its own path. A value
  # is one of our category keys (see Forum::Category::DEFINITIONS). nil leaves
  # the category's topics out. A Discourse category missing from this list
  # stops the import before it starts, so that nothing lands in the wrong
  # place. Each public category goes where most of its topics went in the map.
  #
  # Topics in programming/<track slug> go to Programming with that track (see
  # TRACK_CATEGORY_PARENT).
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

    # Every translation category goes into Translation. A topic in a
    # language's category (i18n/i18n-<locale>) is about that language (see
    # MapCategory).
    "exercism/i18n" => "support_translation",
    "i18n" => "support_translation",
    "i18n/*" => "support_translation",

    # Every bootcamp category goes into our one Bootcamp category, which only
    # the bootcamp's attendees, its mentors and moderators can see.
    "bootcamp" => "bootcamp",
    "bootcamp/*" => "bootcamp",

    # The other private categories stay out.
    "oss-management" => nil,
    "staff" => nil
  }.freeze

  # A topic in programming/<slug> is about the track with that slug.
  TRACK_CATEGORY_PARENT = "programming".freeze
  TRACK_CATEGORY_DESTINATION = "programming".freeze

  # Open: private messages. Our forum has no private messages, so they are
  # left out. To import them, set this to one of our category keys (one only
  # moderators see), and every private message becomes a thread there.
  PRIVATE_MESSAGES_CATEGORY = nil

  # Open: whether imported posts count as approved by moderation. If forum
  # posts have a moderation_status column, imported posts get this status.
  # Moderatable's :skipped means "the post existed before moderation".
  POST_MODERATION_STATUS = :skipped

  # A Discourse topic hidden from the lists (unlisted, usually after flags) is
  # left out, as deleted topics are.
  LEAVE_OUT_UNLISTED = true

  # The announcement on Discourse that the forum was moving here.
  LEFT_OUT_TOPIC_IDS = [107_614].freeze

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

  # topic_users.notification_level. Watching (3) and tracking (2) become a
  # watch, and muted (0) becomes a mute. Discourse counted a topic as unread
  # only at tracking or watching, and our Unread list holds the threads someone
  # watches, so both carry over. Regular (1) becomes nothing, which is how our
  # forum treats a thread someone has only read.
  MUTED_LEVEL = 0
  TRACKING_LEVEL = 2
  WATCHING_LEVEL = 3

  # How many topic_users rows each batch reads from Discourse.
  TOPIC_USERS_BATCH_SIZE = 5_000

  # category_users.notification_level and tag_users.notification_level use the
  # levels above, and one more: watching first post (4) tells someone about
  # each new topic, but not its replies. Our category watch tells people about
  # each new thread, so both watching (3) and watching first post (4) become a
  # category watch. Our forum has no category mutes and no tags, so the import
  # counts those and reports them.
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

  # notifications.notification_type for the unread notifications that come
  # across, and the notification each becomes here. Discourse sends "posted"
  # to the people who watch a topic, and to the people who watch its category
  # or one of its tags when the topic is new, so "posted" about an opening post
  # becomes a new thread. Likes, badges, private messages and the other types
  # stay out.
  NOTIFICATION_TYPES = {
    1 => :forum_mention, # mentioned
    3 => :forum_mention, # quoted
    2 => :forum_post, # replied
    9 => :forum_post, # posted
    17 => :forum_thread # watching first post
  }.freeze

  # How many notifications each batch reads from Discourse.
  NOTIFICATIONS_BATCH_SIZE = 1_000

  # Discourse's draft keys: "new_topic" (or "new_topic_<n>" since Discourse
  # allowed several) for a new topic, and "topic_<id>" for a reply. Drafts of
  # private messages are left out, as the messages are.
  NEW_TOPIC_DRAFT_KEY = /\Anew_topic(?:_\d+)?\z/
  REPLY_DRAFT_KEY = /\Atopic_(\d+)\z/

  # The old forum took only images, up to 4MB. These come across through
  # UploadedImage::Create. An upload of any other type stays as its name, and
  # the import's report counts the uploads in Discourse that aren't images.
  IMAGE_TYPES = {
    "png" => "image/png",
    "jpg" => "image/jpeg",
    "jpeg" => "image/jpeg",
    "gif" => "image/gif",
    "webp" => "image/webp",
    "svg" => "image/svg+xml"
  }.freeze

  # A topic that Discourse deleted, or unlisted, is left out. Its category may
  # have been deleted too, so Run checks this before it places the topic.
  def self.left_out_topic?(topic)
    topic[:deleted_at].present? || (!topic[:visible] && LEAVE_OUT_UNLISTED) || LEFT_OUT_TOPIC_IDS.include?(topic[:id])
  end

  # Our category key for a Discourse category path, nil if its topics stay
  # out, or :unmapped if CATEGORIES doesn't say.
  def self.destination_key(discourse_path)
    return CATEGORIES[discourse_path] if CATEGORIES.key?(discourse_path)
    return TRACK_CATEGORY_DESTINATION if track_category?(discourse_path)

    wildcard = "#{discourse_path.split('/').first}/*"
    return CATEGORIES[wildcard] if discourse_path.include?("/") && CATEGORIES.key?(wildcard)

    :unmapped
  end

  # Discourse's i18n categories, whose topics nobody replied to are left out.
  def self.translation_category?(discourse_path) = destination_key(discourse_path) == "support_translation"

  def self.track_category?(discourse_path)
    parent, child = discourse_path.split("/", 2)
    child.present? && parent == TRACK_CATEGORY_PARENT
  end
end
