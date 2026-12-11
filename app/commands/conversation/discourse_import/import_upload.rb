# Copies one Discourse image into our uploaded images, owned by the author of
# the message that first shows it. The image keeps its old address as its
# origin, so a later run, or another message that shows it, finds it and
# doesn't copy it again (see Conversation::DiscourseImport::Uploads).
#
# If the file can't come across (it isn't one of the image types we take, it
# is missing, or the checks refuse it), this raises UploadLeftOutError, and
# its message says why, for the import's report.
class Conversation::DiscourseImport::ImportUpload
  include Mandate

  initialize_with :user_id, :row, :directory

  def self.origin_for(row) = "#{Conversation::DiscourseImport::FORUM_URL}#{row[:url]}"

  def call
    raise left_out(".#{extension.presence || '(none)'} files") unless content_type
    raise left_out("missing files") if path.nil? || !File.file?(path)

    io = File.open(path, "rb")
    UploadedImage.create!(user_id:, origin: self.class.origin_for(row), file: { io:, filename:, content_type: })
  rescue ActiveRecord::RecordInvalid => e
    raise left_out("files refused by the checks (#{e.record.errors.full_messages.to_sentence})")
  ensure
    # A conversation is imported in a transaction, and Active Storage reads
    # the file when that transaction commits, so the file stays open until
    # then.
    if io
      ActiveRecord::Base.current_transaction.after_commit { io.close }
      ActiveRecord::Base.current_transaction.after_rollback { io.close }
    end
  end

  private
  def left_out(reason) = Conversation::DiscourseImport::UploadLeftOutError.new(reason)

  def content_type = Conversation::DiscourseImport::IMAGE_TYPES[extension]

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
