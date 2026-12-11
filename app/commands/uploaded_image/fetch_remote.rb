# Downloads an image from another site, so that a post can keep its own copy
# (see Forum::Post::CopyRemoteImages). FetchFromPublicWeb keeps the request
# off our own network. On top of its guards, the content type must be an
# image type we accept (or SVG, which UploadedImage::Create turns into a PNG),
# and the size is capped while the body streams in.
#
# It returns an uploaded file, as UploadedImage::Create takes. Any refusal or
# failure raises UploadedImage::FetchRemote::Error.
class UploadedImage::FetchRemote < FetchFromPublicWeb
  CONTENT_TYPES = (UploadedImage::CONTENT_TYPES + %w[image/svg+xml]).freeze

  private
  def accept = "image/*"
  def user_agent = "Exercism image copier"
  def description = "the image"

  def read(uri, response)
    content_type = content_type_of(response)
    raise Error, "#{content_type.presence || 'no type'} is not an accepted image type" unless CONTENT_TYPES.include?(content_type)
    raise Error, "the image is too big" if response["content-length"].to_i > UploadedImage::MAX_SIZE

    uploaded_file(uri, read_body(response), content_type)
  end

  def read_body(response)
    body = +"".b
    response.read_body do |chunk|
      body << chunk
      raise Error, "the image is too big" if body.bytesize > UploadedImage::MAX_SIZE
    end
    body
  end

  def uploaded_file(uri, body, content_type)
    tempfile = Tempfile.new("remote-image", binmode: true)
    tempfile.write(body)
    tempfile.rewind
    ActionDispatch::Http::UploadedFile.new(tempfile:, filename: filename_for(uri), type: content_type)
  end

  def filename_for(uri)
    name = File.basename(uri.path.to_s)
    name.presence && name != "/" ? name : "image"
  end
end
