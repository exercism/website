# An SVG can hold script, and uploads are served from our own domain, so an SVG
# is drawn as a PNG here, and only the PNG is stored. A file counts as an SVG if
# its type or name says so, or if its content starts like markup, because a
# browser can send a file with the wrong type or name.
#
# origin is the address of an image copied from another site (see
# Forum::Post::CopyRemoteImages).
class Forum::Upload::Create
  include Mandate

  initialize_with :user, :file, origin: nil

  def call
    Forum::Upload.create!(user:, origin:, file: svg? ? png_from_svg : file)
  end

  private
  def svg?
    file.content_type.to_s.casecmp?("image/svg+xml") ||
      File.extname(file.original_filename.to_s).casecmp?(".svg") ||
      markup?
  end

  # None of the image formats we accept starts with "<", but XML and HTML do.
  def markup?
    head = file.read(MARKUP_PROBE_BYTES).to_s
    file.rewind
    head.b.delete_prefix(UTF8_BOM).lstrip.start_with?("<")
  end

  def png_from_svg
    reject!("must be smaller than 5MB") if file.size > Forum::Upload::MAX_SIZE

    png = Forum::Upload::ConvertSVG.(file.read)
    { io: StringIO.new(png), filename: "#{File.basename(file.original_filename.to_s, '.*').presence || 'image'}.png",
      content_type: "image/png" }
  rescue InvalidSVGError
    reject!("must be a valid SVG image")
  rescue SVGTooComplexError
    reject!("is an SVG image too complex for us to convert")
  end

  def reject!(message)
    upload = Forum::Upload.new(user:)
    upload.errors.add(:file, message)
    raise ActiveRecord::RecordInvalid, upload
  end

  MARKUP_PROBE_BYTES = 512
  UTF8_BOM = "\xEF\xBB\xBF".b.freeze
  private_constant :MARKUP_PROBE_BYTES, :UTF8_BOM
end
