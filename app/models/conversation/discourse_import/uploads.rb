# Gives the URL of a conversation's copy of a Discourse upload, found by its
# SHA1 digest, and copies the file across the first time it is asked for.
# Discourse's files are read from a copy of its uploads folder (the folder
# that holds `default`). If an upload can't come across (see
# Conversation::DiscourseImport::ImportUpload), it has no URL, the message
# keeps its name as text, and `left_out` counts it under the reason.
class Conversation::DiscourseImport::Uploads
  attr_reader :imported_count, :left_out

  def initialize(source, directory)
    @source = source
    @directory = directory
    @rows = {}
    @imported_count = 0
    @left_out = Hash.new(0)
  end

  # The uploads of the conversation being imported now.
  attr_accessor :conversation

  def url_for(digest)
    row = rows.key?(digest) ? rows[digest] : (rows[digest] = source.upload(digest))
    return left_out!("uploads missing from Discourse's table") if row.nil?

    upload = conversation.uploads.find_by(discourse_id: row[:id]) || import(row)
    upload&.url
  end

  private
  attr_reader :source, :directory, :rows

  def import(row)
    Conversation::DiscourseImport::ImportUpload.(conversation, row, directory).tap { @imported_count += 1 }
  rescue Conversation::DiscourseImport::UploadLeftOutError => e
    left_out!(e.message)
  end

  def left_out!(reason)
    left_out[reason] += 1
    nil
  end
end
