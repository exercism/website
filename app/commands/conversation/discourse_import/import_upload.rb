# Copies one Discourse image into a conversation's uploads. The upload keeps
# its Discourse id, so a later run finds it and doesn't copy it again.
#
# If the file can't come across (it isn't one of the image types we take, it
# is missing, or the checks refuse it), this raises UploadLeftOutError, and
# its message says why, for the import's report.
class Conversation::DiscourseImport::ImportUpload
  include Mandate

  initialize_with :conversation, :row, :directory

  def call
    raise left_out(".#{extension.presence || '(none)'} files") unless content_type
    raise left_out("missing files") if path.nil? || !File.file?(path)

    File.open(path, "rb") do |io|
      conversation.uploads.create!(discourse_id: row[:id], file: { io:, filename:, content_type: })
    end
  rescue ActiveRecord::RecordInvalid => e
    raise left_out("files refused by the checks (#{e.record.errors.full_messages.to_sentence})")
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
