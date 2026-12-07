# Copies one Discourse upload into our uploads, through Forum::Upload::Create,
# so that the usual checks apply and SVGs become PNGs. Our uploads are images,
# so anything else (a PDF or a zip) gives nil, as does a missing file or one
# that the checks refuse. The upload remembers its Discourse id, so a later
# run finds it and doesn't copy it again.
class Forum::DiscourseImport::ImportUpload
  include Mandate

  initialize_with :row, :directory, :user_id

  def call
    return unless IMAGE_TYPES.key?(extension)
    return if path.nil? || !File.file?(path)

    # Forum::Upload::Create takes a file as a browser sends it, which Rails
    # keeps in a Tempfile.
    tempfile = Tempfile.new(["discourse-upload", ".#{extension}"], binmode: true)
    IO.copy_stream(path, tempfile)
    tempfile.rewind
    file = ActionDispatch::Http::UploadedFile.new(tempfile:, filename:, type: IMAGE_TYPES[extension])
    Forum::Upload::Create.(User.find(user_id), file).tap do |upload|
      upload.update_column(:discourse_id, row[:id])
    end
  rescue ActiveRecord::RecordInvalid
    nil
  ensure
    tempfile&.close!
  end

  private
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
