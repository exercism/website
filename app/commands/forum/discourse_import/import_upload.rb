# Copies one Discourse upload into our uploads. An image goes through
# Forum::Upload::Create, so that the usual checks apply and SVGs become PNGs.
# A file of one of the types in Forum::DiscourseImport::ATTACHMENT_TYPES is
# stored as it is, for posts to link to. The upload remembers its Discourse id,
# so a later run finds it and doesn't copy it again.
#
# If the file can't come across, this raises UploadLeftOutError, and its
# message says why, for the import's report.
class Forum::DiscourseImport::ImportUpload
  include Mandate

  initialize_with :row, :directory, :user_id

  def call
    raise left_out(".#{extension.presence || '(none)'} files") unless image? || attachment?
    raise left_out("missing files") if path.nil? || !File.file?(path)
    raise left_out("files over 25MB") if File.size(path) > Forum::Upload::MAX_IMPORTED_SIZE

    image? ? import_image : import_attachment
  rescue ActiveRecord::RecordInvalid => e
    raise left_out("files refused by the checks (#{e.record.errors.full_messages.to_sentence})")
  end

  private
  # Forum::Upload::Create takes a file as a browser sends it, which Rails
  # keeps in a Tempfile.
  def import_image
    tempfile = Tempfile.new(["discourse-upload", ".#{extension}"], binmode: true)
    IO.copy_stream(path, tempfile)
    tempfile.rewind
    file = ActionDispatch::Http::UploadedFile.new(tempfile:, filename:, type: IMAGE_TYPES[extension])
    Forum::Upload::Create.(user, file, discourse_id: row[:id])
  ensure
    tempfile&.close!
  end

  def import_attachment
    File.open(path, "rb") do |io|
      Forum::Upload.create!(user:, discourse_id: row[:id],
        file: { io:, filename:, content_type: Forum::DiscourseImport::ATTACHMENT_TYPES[extension] })
    end
  end

  def image? = IMAGE_TYPES.key?(extension)
  def attachment? = Forum::DiscourseImport::ATTACHMENT_TYPES.key?(extension)

  def user = User.find(user_id)

  def left_out(reason) = Forum::DiscourseImport::UploadLeftOutError.new(reason)

  memoize
  def extension = (row[:extension].presence || File.extname(row[:url].to_s).delete_prefix(".")).to_s.downcase

  def filename = row[:original_filename].presence || File.basename(row[:url].to_s)

  # Discourse's url is "/uploads/default/original/1X/<sha1>.png" for a file on
  # its own disk, and the folder we were given holds "default". A url that
  # would lead outside that folder gives nil.
  memoize
  def path
    relative = row[:url].to_s.delete_prefix("/uploads/")
    return if relative == row[:url].to_s

    root = File.expand_path(directory)
    full = File.expand_path(relative, root)
    full if full.start_with?("#{root}/")
  end

  IMAGE_TYPES = {
    "png" => "image/png",
    "jpg" => "image/jpeg",
    "jpeg" => "image/jpeg",
    "gif" => "image/gif",
    "webp" => "image/webp",
    "svg" => "image/svg+xml"
  }.freeze
  private_constant :IMAGE_TYPES
end
