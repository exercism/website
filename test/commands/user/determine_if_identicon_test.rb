require "test_helper"

class User::DetermineIfIdenticonTest < ActiveSupport::TestCase
  test "recognises GitHub's identicon layout" do
    assert User::DetermineIfIdenticon.(identicon)
  end

  test "rejects a 420x420 picture with more than two colours" do
    refute User::DetermineIfIdenticon.(identicon(extra_colour: true))
  end

  test "rejects other sizes and formats" do
    refute User::DetermineIfIdenticon.(File.binread(Rails.root.join("app", "images", "favicon.png")))
    refute User::DetermineIfIdenticon.(Vips::Image.new_from_buffer(identicon, "").write_to_buffer(".jpg"))
    refute User::DetermineIfIdenticon.(nil)
  end

  private
  def identicon(extra_colour: false)
    image = (Vips::Image.black(420, 420, bands: 3) + [240, 240, 240]).cast(:uchar)
    image = image.draw_rect([121, 175, 204], 35, 35, 70, 70, fill: true)
    image = image.draw_rect([10, 20, 30], 175, 175, 70, 70, fill: true) if extra_colour
    image.write_to_buffer(".png")
  end
end
