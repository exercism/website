# Copies one Discourse image into an UploadedImage, through
# UploadedImage::Create, so that the usual checks apply and SVGs become PNGs.
# The image remembers its Discourse id, so a later run finds it and doesn't
# copy it again.
#
# If the file can't come across (it isn't an image, it is missing, or the
# checks refuse it), this raises UploadLeftOutError, and its message says
# why, for the import's report.
class Forum::DiscourseImport::ImportUpload
  include Mandate

  initialize_with :row, :directory, :user_id

  def call
    raise left_out(".#{extension.presence || '(none)'} files") unless content_type
    raise left_out("missing files") if path.nil? || !File.file?(path)

    # UploadedImage::Create takes a file as a browser sends it, which Rails
    # keeps in a Tempfile.
    tempfile = Tempfile.new(["discourse-upload", ".#{extension}"], binmode: true)
    IO.copy_stream(path, tempfile)
    tempfile.rewind
    file = ActionDispatch::Http::UploadedFile.new(tempfile:, filename:, type: content_type)
    UploadedImage::Create.(User.find(user_id), file, discourse_id: row[:id])
  rescue ActiveRecord::RecordInvalid => e
    raise left_out("files refused by the checks (#{e.record.errors.full_messages.to_sentence})")
  ensure
    # A topic is imported in a transaction, and Active Storage uploads the
    # file when that transaction commits, so the Tempfile stays until then.
    # Outside a transaction, the upload has happened already and the
    # Tempfile goes now.
    if tempfile
      ActiveRecord::Base.current_transaction.after_commit { tempfile.close! }
      ActiveRecord::Base.current_transaction.after_rollback { tempfile.close! }
    end
  end

  private
  def left_out(reason) = Forum::DiscourseImport::UploadLeftOutError.new(reason)

  def content_type = Forum::DiscourseImport::IMAGE_TYPES[extension]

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
end
