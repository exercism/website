require "test_helper"

class ViewComponents::HandleWithFlairTest < ActionView::TestCase
  include IconsHelper
  include Propshaft::Helper

  test "nothing with no flair" do
    handle = "iHiD"

    expected = %(<span class="inline-flex items-center leading-150">#{handle}</span>)
    actual = render(ViewComponents::HandleWithFlair.new(handle, nil))
    assert_equal expected, actual
  end

  test "defaults are correct" do
    handle = "iHiD"
    flair = 'insider'
    title = 'An Exercism Insider'
    alt = "#{title}'s flair"

    expected = tag.span(class: 'inline-flex items-center leading-150') do
      safe_join([
        handle,
        icon(:insiders, alt, style: "all:unset; height: 13px; width: 13px; margin-inline-start: 4px; margin-bottom: 1px", title:)
      ].compact)
    end

    actual = render(ViewComponents::HandleWithFlair.new(handle, flair))
    assert_equal expected, actual
  end

  test "size changes correctly" do
    actual = render(ViewComponents::HandleWithFlair.new('x', :insider, size: :large))
    assert_includes actual, "17px"
    refute_includes actual, "13px"
  end

  test "every flair has an icon and a title" do
    User.flairs.each_key do |flair|
      actual = render(ViewComponents::HandleWithFlair.new('x', flair))

      assert_includes actual, "<img"
      refute_match(/translation missing/i, actual, flair)
    end
  end

  test "top OSS contributors and roles show their own icons" do
    assert_includes render(ViewComponents::HandleWithFlair.new('x', :top_oss_contributor)), "flair-top-oss-contributor"
    assert_includes render(ViewComponents::HandleWithFlair.new('x', :moderator)), "flair-moderator"
    assert_includes render(ViewComponents::HandleWithFlair.new('x', :supermentor)), "flair-supermentor"
    assert_includes render(ViewComponents::HandleWithFlair.new('x', :staff)), "staff-flair"
  end
end
