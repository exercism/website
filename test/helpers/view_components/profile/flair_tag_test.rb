require "test_helper"

class ViewComponents::Profile::FlairTagTest < ActionView::TestCase
  test "renders nothing without a flair" do
    assert_nil ViewComponents::Profile::FlairTag.new(nil).to_s
  end

  test "renders the founder tag" do
    html = render(ViewComponents::Profile::FlairTag.new(:founder))

    assert_includes html, %(class="tag founder")
    assert_includes html, "staff-flair"
    assert_includes html, "Exercism Founder"
  end

  test "every flair has a title" do
    User.flairs.each_key do |flair|
      html = render(ViewComponents::Profile::FlairTag.new(flair))

      refute_match(/translation missing/i, html, flair)
    end
  end
end
