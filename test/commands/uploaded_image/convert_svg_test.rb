require "test_helper"

class UploadedImage::ConvertSVGTest < ActiveSupport::TestCase
  test "draws an SVG as a PNG 1200 pixels wide" do
    png = UploadedImage::ConvertSVG.(file_fixture("uploaded_images/diagram.svg").read)

    assert png.start_with?("\x89PNG".b)
    assert_equal [1200, 600], dimensions(png)
  end

  test "keeps a tall SVG within 2400 pixels" do
    png = UploadedImage::ConvertSVG.(svg(%(<rect width="10" height="100"/>), view_box: "0 0 10 100"))

    assert_equal [240, 2400], dimensions(png)
  end

  test "draws nothing for images outside the SVG" do
    blank = UploadedImage::ConvertSVG.(svg(""))
    image = Rails.root.join("app", "images", "favicon.png")

    ["file://#{image}", image.to_s, "favicon.png", "https://exercism.org/favicon.ico"].each do |href|
      assert_equal blank, UploadedImage::ConvertSVG.(svg(%(<image width="32" height="32" href="#{href}"/>))), href
    end
  end

  test "draws images embedded in the SVG" do
    blank = UploadedImage::ConvertSVG.(svg(""))
    data = Base64.strict_encode64(Rails.root.join("app", "images", "favicon.png").binread)

    refute_equal blank, UploadedImage::ConvertSVG.(svg(%(<image width="32" height="32" href="data:image/png;base64,#{data}"/>)))
  end

  test "rejects a malformed SVG" do
    assert_raises InvalidSVGError do
      UploadedImage::ConvertSVG.(file_fixture("uploaded_images/malformed.svg").read)
    end
  end

  test "rejects markup that isn't an SVG" do
    assert_raises InvalidSVGError do
      UploadedImage::ConvertSVG.("<html><body><script>alert(1)</script></body></html>")
    end
  end

  test "rejects data that isn't markup" do
    assert_raises InvalidSVGError do
      UploadedImage::ConvertSVG.(Rails.root.join("app", "images", "favicon.png").binread)
    end
  end

  test "rejects an SVG that takes too long to draw" do
    # IO.select returns nil when its timeout passes.
    IO.stubs(:select).returns(nil)

    assert_raises SVGTooComplexError do
      UploadedImage::ConvertSVG.(file_fixture("uploaded_images/diagram.svg").read)
    end
  end

  test "rejects an SVG that draws as a PNG too big to upload" do
    noise = %(<filter id="n"><feTurbulence baseFrequency="0.9" numOctaves="4"/></filter>) +
            %(<rect width="1200" height="2400" filter="url(#n)"/>)

    assert_raises SVGTooComplexError do
      UploadedImage::ConvertSVG.(svg(noise, view_box: "0 0 1200 2400"))
    end
  end

  private
  def svg(content, view_box: "0 0 32 32")
    %(<svg xmlns="http://www.w3.org/2000/svg" viewBox="#{view_box}">#{content}</svg>)
  end

  # A PNG's width and height are the first two fields of its IHDR chunk.
  def dimensions(png) = png.byteslice(16, 8).unpack("NN")
end
