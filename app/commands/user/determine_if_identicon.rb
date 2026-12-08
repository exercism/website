# GitHub gives each user without a picture a generated identicon: a 420x420
# PNG of one colour on a #f0f0f0 background. GitHub serves one even for
# deleted accounts, and checking the image needs no login.
class User::DetermineIfIdenticon
  include Mandate

  SIZE = 420
  BACKGROUND = [240, 240, 240].freeze

  initialize_with :image

  def call
    return false unless Marcel::MimeType.for(StringIO.new(image.to_s)) == "image/png"
    return false unless vips.width == SIZE && vips.height == SIZE

    colours.size == 2 && colours.include?(BACKGROUND)
  end

  private
  memoize
  def vips = Vips::Image.new_from_buffer(image, "")

  memoize
  def colours
    flat = vips.has_alpha? ? vips.flatten(background: [255]) : vips
    flat = flat.colourspace(:srgb)
    flat.write_to_memory.unpack("C*").each_slice(flat.bands).to_a.uniq
  end
end
