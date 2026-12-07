# Gives the URL of our copy of a Discourse upload, found by its SHA1 digest, and
# copies the file across the first time it is asked for. Discourse's files
# are read from a copy of its uploads folder (the folder that holds
# `default/original`). If an upload isn't an image, or its file is missing,
# it has no URL, and the post keeps its name as text (see
# Forum::DiscourseImport::ConvertMarkdown).
class Forum::DiscourseImport::Uploads
  attr_reader :imported_count, :missing

  def initialize(source, directory, users)
    @source = source
    @directory = directory
    @users = users
    @urls = {}
    @imported_count = 0
    @missing = Set.new
  end

  def url_for(digest)
    return urls[digest] if urls.key?(digest)

    urls[digest] = find_url(digest)
  end

  def forget! = urls.clear

  private
  attr_reader :source, :directory, :users, :urls

  def find_url(digest)
    row = source.upload(digest)
    return missing!(digest) if row.nil?

    upload = Forum::Upload.find_by(discourse_id: row[:id]) || import(row)
    upload ? upload.url : missing!(digest)
  end

  def import(row)
    Forum::DiscourseImport::ImportUpload.(row, directory, users[row[:user_id]]).tap do |upload|
      @imported_count += 1 if upload
    end
  end

  def missing!(digest)
    missing << digest
    nil
  end
end
