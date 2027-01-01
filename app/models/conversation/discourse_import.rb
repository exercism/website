module Conversation::DiscourseImport
  FORUM_URL = "https://forum.exercism.org".freeze

  DISCOBOT_USERNAME = "discobot".freeze

  REGULAR_POST_TYPE = 1

  # Leave out SVGs, because an SVG served from our own domain could run script.
  IMAGE_TYPES = {
    "png" => "image/png",
    "jpg" => "image/jpeg",
    "jpeg" => "image/jpeg",
    "gif" => "image/gif",
    "webp" => "image/webp"
  }.freeze

  class UploadLeftOutError < RuntimeError; end
  class MessagesInUseError < RuntimeError; end
end
