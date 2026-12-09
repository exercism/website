# Imports the private messages from the old Discourse forum
# (forum.exercism.org) as conversations.
# `bin/rails "messages:import_discourse[<database url>,<uploads directory>]"`
# runs it (see Conversation::DiscourseImport::Run).
#
# It imports the user-to-user messages that weren't deleted, and leaves out
# every conversation with Discourse's tutorial bot. Discourse kept a separate
# topic for each conversation people started, so several topics can be
# between the same people. They become one conversation, with the messages
# in date order, and the topics' titles are dropped.
module Conversation::DiscourseImport
  # The old forum's address. An imported image keeps its address there as its
  # origin (see Conversation::DiscourseImport::ImportUpload).
  FORUM_URL = "https://forum.exercism.org".freeze

  # Discourse's tutorial bot, by its username.
  DISCOBOT_USERNAME = "discobot".freeze

  # Discourse's system user. Its messages become messages from our system user.
  DISCOURSE_SYSTEM_USER_ID = -1

  # The Discourse post type of a normal post. The others (moderator actions,
  # small actions such as "removed alice", and whispers) are left out.
  REGULAR_POST_TYPE = 1

  # The images that come across. Anything else, SVGs included, stays as its
  # name, because an SVG served from our own domain could run script.
  IMAGE_TYPES = {
    "png" => "image/png",
    "jpg" => "image/jpeg",
    "jpeg" => "image/jpeg",
    "gif" => "image/gif",
    "webp" => "image/webp"
  }.freeze

  class UploadLeftOutError < RuntimeError; end
end
