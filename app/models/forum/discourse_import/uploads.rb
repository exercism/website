# Finds our copy of a Discourse upload by its SHA1 digest, and copies the file
# across the first time it is asked for. Discourse's files are read from a copy
# of its uploads folder (the folder that holds `default`). If an upload can't
# come across (see Forum::DiscourseImport::ImportUpload), the post keeps its
# name as text, and `left_out` counts it under the reason.
class Forum::DiscourseImport::Uploads
  Copy = Struct.new(:url, :image, keyword_init: true)

  attr_reader :imported_count, :left_out

  def initialize(source, directory, users)
    @source = source
    @directory = directory
    @users = users
    @copies = {}
    @imported_count = 0
    @left_out = Hash.new(0)
  end

  # Our copy's URL and whether it is an image, or nil.
  def find(digest)
    return copies[digest] if copies.key?(digest)

    copies[digest] = find_copy(digest)
  end

  def url_for(digest) = find(digest)&.url

  def forget! = copies.clear

  private
  attr_reader :source, :directory, :users, :copies

  def find_copy(digest)
    row = source.upload(digest)
    return left_out!("uploads missing from Discourse's table") if row.nil?

    upload = Forum::Upload.find_by(discourse_id: row[:id]) || import(row)
    upload && Copy.new(url: upload.url, image: upload.image?)
  end

  def import(row)
    Forum::DiscourseImport::ImportUpload.(row, directory, users[row[:user_id]]).tap { @imported_count += 1 }
  rescue Forum::DiscourseImport::UploadLeftOutError => e
    left_out!(e.message)
  end

  def left_out!(reason)
    left_out[reason] += 1
    nil
  end
end
