# An SVG can hold script, and uploads are served from our own domain, so an SVG
# is drawn as a PNG here, and only the PNG is stored. A file counts as an SVG if
# its type or name says so, or if its content starts like markup, because a
# browser can send a file with the wrong type or name.
#
# Any other file must have the content of an image type we accept. Active
# Storage goes by the file's name when it can't tell the type from the content,
# so a text file named notes.png would otherwise be stored as a PNG.
#
# origin is the address of an image copied from another site (see
# Forum::Post::CopyRemoteImages).
class UploadedImage::Create
  include Mandate

  initialize_with :user, :file, origin: nil, discourse_id: nil

  def call
    return UploadedImage.create!(user:, origin:, discourse_id:, file: png_from_svg) if svg?

    reject!(:not_an_image) unless image_content?
    UploadedImage.create!(user:, origin:, discourse_id:, file:)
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

  def image_content? = UploadedImage::CONTENT_TYPES.include?(Marcel::MimeType.for(file))

  def png_from_svg
    reject!(:too_big) if file.size > UploadedImage::MAX_SIZE

    png = UploadedImage::ConvertSVG.(file.read)
    { io: StringIO.new(png), filename: "#{File.basename(file.original_filename.to_s, '.*').presence || 'image'}.png",
      content_type: "image/png" }
  rescue InvalidSVGError
    reject!(:invalid_svg)
  rescue SVGTooComplexError
    reject!(:svg_too_complex)
  end

  def reject!(error)
    image = UploadedImage.new(user:)
    image.errors.add(:file, error)
    raise ActiveRecord::RecordInvalid, image
  end

  MARKUP_PROBE_BYTES = 512
  UTF8_BOM = "\xEF\xBB\xBF".b.freeze
  private_constant :MARKUP_PROBE_BYTES, :UTF8_BOM
end
