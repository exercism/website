class Conversation::DiscourseImport::Uploads
  attr_reader :imported_count, :left_out

  def initialize(source, directory)
    @source = source
    @directory = directory
    @rows = {}
    @imported_count = 0
    @left_out = Hash.new(0)
  end

  # Set to the author of each message before it is converted, because they own any image it copies first.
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
