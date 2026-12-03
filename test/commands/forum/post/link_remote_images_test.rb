require "test_helper"

class Forum::Post::LinkRemoteImagesTest < ActiveSupport::TestCase
  test "turns an image on another site into a link" do
    html = '<p><img src="https://elsewhere.example.com/x.png" alt="A cat"></p>'

    assert_equal '<p><a href="https://elsewhere.example.com/x.png" rel="nofollow">A cat</a></p>', Forum::Post::LinkRemoteImages.(html)
  end

  test "uses the address as the link text when there is no alt text" do
    html = '<img src="http://elsewhere.example.com/x.png">'

    assert_equal '<a href="http://elsewhere.example.com/x.png" rel="nofollow">http://elsewhere.example.com/x.png</a>',
      Forum::Post::LinkRemoteImages.(html)
  end

  test "treats an address without a scheme as https" do
    html = '<img src="//elsewhere.example.com/x.png" alt="x">'

    assert_includes Forum::Post::LinkRemoteImages.(html), 'href="https://elsewhere.example.com/x.png"'
  end

  test "leaves our own images, and relative ones, alone" do
    own = "#{Exercism::Routes.root_url}rails/active_storage/blobs/proxy/abc/cat.png"
    html = %(<img src="#{own}" alt="a"><img src="/rails/x.png" alt="b">)

    assert_equal html, Forum::Post::LinkRemoteImages.(html)
  end

  test "drops an image that is not on the web, keeping its alt text" do
    assert_equal "pixel", Forum::Post::LinkRemoteImages.('<img src="data:image/gif;base64,R0lGOD" alt="pixel">')
    assert_equal "", Forum::Post::LinkRemoteImages.('<img src="javascript:alert(1)">')
  end

  test "escapes the alt text" do
    html = '<img src="https://elsewhere.example.com/x.png" alt="&lt;script&gt;">'

    assert_includes Forum::Post::LinkRemoteImages.(html), "&lt;script&gt;"
  end

  test "renders a post's remote images as links, from markdown or html" do
    markdown = "![One](https://elsewhere.example.com/a.png)\n\n<img src=\"https://elsewhere.example.com/b.png\" alt=\"Two\">"

    html = Forum::Post::RenderMarkdown.(markdown)

    refute_includes html, "<img"
    assert_includes html, '<a href="https://elsewhere.example.com/a.png" rel="nofollow">One</a>'
    assert_includes html, '<a href="https://elsewhere.example.com/b.png" rel="nofollow">Two</a>'
  end
end
