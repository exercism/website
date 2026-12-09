# Gives the URL of our copy of a Discourse upload, found by its SHA1 digest,
# and copies the file into our uploaded images the first time it is asked
# for. Each message that shows the image records a reference to it (see
# UsesUploadedImages), so the image stays while any message shows it.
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

  # The author of the message being imported now, who owns any image it
  # copies first.
  attr_accessor :user_id

  def url_for(digest)
    row = rows.key?(digest) ? rows[digest] : (rows[digest] = source.upload(digest))
    return left_out!("uploads missing from Discourse's table") if row.nil?

    image = UploadedImage.find_by(origin: Conversation::DiscourseImport::ImportUpload.origin_for(row)) || import(row)
    image&.url
  end

  private
  attr_reader :source, :directory, :rows

  def import(row)
    Conversation::DiscourseImport::ImportUpload.(user_id, row, directory).tap { @imported_count += 1 }
  rescue Conversation::DiscourseImport::UploadLeftOutError => e
    left_out!(e.message)
  end

  def left_out!(reason)
    left_out[reason] += 1
    nil
  end
end
