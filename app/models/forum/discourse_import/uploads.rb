class Forum::DiscourseImport::Uploads
  attr_reader :imported_count, :left_out

  def initialize(source, directory, users)
    @source = source
    @directory = directory
    @users = users
    @urls = {}
    @imported_count = 0
    @left_out = Hash.new(0)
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
    return left_out!("uploads missing from Discourse's table") if row.nil?

    upload = UploadedImage.find_by(discourse_id: row[:id]) || import(row)
    upload&.url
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
