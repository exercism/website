class Forum::DiscourseImport::ImportUpload
  include Mandate

  initialize_with :row, :directory, :user_id

  def call
    raise left_out(".#{extension.presence || '(none)'} files") unless content_type
    raise left_out("missing files") if path.nil? || !File.file?(path)

    # Wrap the file as a browser upload, because UploadedImage::Create takes one.
    tempfile = Tempfile.new(["discourse-upload", ".#{extension}"], binmode: true)
    IO.copy_stream(path, tempfile)
    tempfile.rewind
    file = ActionDispatch::Http::UploadedFile.new(tempfile:, filename:, type: content_type)
    UploadedImage::Create.(User.find(user_id), file, discourse_id: row[:id])
  rescue ActiveRecord::RecordInvalid => e
    raise left_out("files refused by the checks (#{e.record.errors.full_messages.to_sentence})")
  ensure
    # Keep the Tempfile until the topic's transaction commits, because Active Storage uploads the file then.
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

  memoize
  def path
    relative = row[:url].to_s.delete_prefix("/uploads/")
    return if relative == row[:url].to_s

    root = File.expand_path(directory)
    full = File.expand_path(relative, root)
    full if full.start_with?("#{root}/")
  end
end
