require "test_helper"

class Forum::Post::CopyRemoteImagesTest < ActiveSupport::TestCase
  PNG = File.binread(Rails.root.join("app", "images", "favicon.png"))

  test "copies a markdown image into our uploads and rewrites the post" do
    stub_image "https://img.example.com/cat.png"
    post = create :forum_post, content_markdown: "Look: ![A cat](https://img.example.com/cat.png) done"

    freeze_time do
      Forum::Post::CopyRemoteImages.(post)

      post.reload
      upload = UploadedImage.last
      assert_equal "Look: ![A cat](#{upload.url}) done", post.content_markdown
      assert_includes post.content_html, %(<img src="#{upload.url}" alt="A cat">)
      assert_equal post.user, upload.user
      assert_equal 0, post.revisions_count
      assert_nil post.edited_at
    end
  end

  test "copies an img tag, and a markdown image with a title" do
    stub_image "https://img.example.com/a.png"
    stub_image "https://img.example.com/b.png"
    post = create :forum_post,
      content_markdown: %(<img src="https://img.example.com/a.png" alt="A">\n\n![B](https://img.example.com/b.png "Bee"))

    Forum::Post::CopyRemoteImages.(post)

    urls = UploadedImage.order(:id).map(&:url)
    assert_equal %(<img src="#{urls[0]}" alt="A">\n\n![B](#{urls[1]} "Bee")), post.reload.content_markdown
  end

  {
    "a capitalised scheme and host" => "![](HTTPS://IMG.example.com/a.png)",
    "the default port" => "![](https://img.example.com:443/a.png)",
    "a space in angle brackets" => "![](<https://img.example.com/a b.png>)",
    "a letter that isn't ASCII" => "![](https://img.example.com/caf\u00e9.png)",
    "escaped brackets" => "![](https://img.example.com/a\\(1\\).png)",
    "an entity in an img tag" => %(<img src="https://img.example.com/a.png?x=1&amp;y=2">),
    "a reference" => "![A cat][cat]\n\n[cat]: https://img.example.com/a.png",
    "brackets in the alt text" => "![A [small] cat](https://img.example.com/a.png)"
  }.each do |form, markdown|
    test "copies an image written with #{form}" do
      Resolv.stubs(:getaddresses).returns(["93.184.216.34"])
      stub_request(:get, /img\.example\.com/).to_return(body: PNG, headers: { "Content-Type" => "image/png" })
      post = create :forum_post, content_markdown: markdown

      Forum::Post::CopyRemoteImages.(post)

      assert_equal 1, UploadedImage.count
      assert_includes post.reload.content_html, %(<img src="#{UploadedImage.last.url}")
    end
  end

  test "doesn't download an image whose address it can't find in the markdown" do
    markdown = "![a [b [c]] d](https://img.example.com/a.png)"
    post = create :forum_post, content_markdown: markdown
    UploadedImage::FetchRemote.expects(:call).never

    Forum::Post::CopyRemoteImages.(post)

    assert_equal markdown, post.reload.content_markdown
  end

  test "copies an image used twice once" do
    stub_image "https://img.example.com/cat.png"
    post = create :forum_post, content_markdown: "![](https://img.example.com/cat.png) ![](https://img.example.com/cat.png)"

    Forum::Post::CopyRemoteImages.(post)

    assert_equal 1, UploadedImage.count
    assert_equal 2, post.reload.content_markdown.scan(UploadedImage.last.url).size
  end

  test "turns an SVG into a PNG on the way" do
    svg = File.read(Rails.root.join("test", "fixtures", "files", "uploaded_images", "diagram.svg"))
    stub_image "https://img.example.com/logo.svg", body: svg, type: "image/svg+xml"
    post = create :forum_post, content_markdown: "![Logo](https://img.example.com/logo.svg)"

    Forum::Post::CopyRemoteImages.(post)

    assert_equal "image/png", UploadedImage.last.file.content_type
    assert_includes post.reload.content_markdown, ".png)"
  end

  test "leaves an image that can't be copied as it is, and copies the others" do
    stub_image "https://img.example.com/good.png"
    stub_request(:get, "https://img.example.com/gone.png").to_return(status: 404)
    post = create :forum_post, content_markdown: "![Gone](https://img.example.com/gone.png) ![Good](https://img.example.com/good.png)"

    Forum::Post::CopyRemoteImages.(post)

    post.reload
    assert_includes post.content_markdown, "![Gone](https://img.example.com/gone.png)"
    assert_includes post.content_markdown, "![Good](#{UploadedImage.last.url})"
    assert_includes post.content_html, '<a href="https://img.example.com/gone.png" rel="nofollow">Gone</a>'
  end

  test "leaves the post alone if nothing can be copied" do
    stub_request(:get, "https://img.example.com/gone.png").to_return(status: 500)
    Resolv.stubs(:getaddresses).with("img.example.com").returns(["93.184.216.34"])
    post = create :forum_post, content_markdown: "![](https://img.example.com/gone.png)"
    html = post.content_html

    Forum::Post::CopyRemoteImages.(post)

    assert_equal "![](https://img.example.com/gone.png)", post.reload.content_markdown
    assert_equal html, post.content_html
    assert_equal 0, UploadedImage.count
  end

  test "doesn't fetch from a private address" do
    post = create :forum_post, content_markdown: "![](http://169.254.169.254/latest/meta-data/x.png) ![](http://127.0.0.1/y.png)"

    Forum::Post::CopyRemoteImages.(post)

    assert_not_requested :get, /169\.254\.169\.254|127\.0\.0\.1/
    assert_equal 0, UploadedImage.count
  end

  test "doesn't copy a file of the wrong type" do
    stub_image "https://img.example.com/page.png", body: "<html></html>", type: "text/html"
    post = create :forum_post, content_markdown: "![](https://img.example.com/page.png)"

    Forum::Post::CopyRemoteImages.(post)

    assert_equal 0, UploadedImage.count
  end

  test "ignores our own images, relative ones and addresses in code" do
    own = "#{Exercism::Routes.root_url}rails/active_storage/blobs/proxy/abc/cat.png"
    markdown = "![](#{own}) ![](/x.png)\n\n```\n![](https://img.example.com/code.png)\n```"
    post = create :forum_post, content_markdown: markdown

    Forum::Post::CopyRemoteImages.(post)

    assert_not_requested :get, /img\.example\.com/
    assert_equal markdown, post.reload.content_markdown
  end

  test "copies no more than the limit" do
    markdown = (1..12).map { |i| "![](https://img.example.com/#{i}.png)" }.join(" ")
    Resolv.stubs(:getaddresses).with("img.example.com").returns(["93.184.216.34"])
    (1..12).each { |i| stub_request(:get, "https://img.example.com/#{i}.png").to_return(body: PNG, headers: { "Content-Type" => "image/png" }) }
    post = create :forum_post, content_markdown: markdown

    Forum::Post::CopyRemoteImages.(post)

    assert_equal Forum::Post::CopyRemoteImages::MAX_IMAGES, UploadedImage.count
  end

  test "doesn't overwrite an edit made while it was copying" do
    stub_image "https://img.example.com/cat.png"
    post = create :forum_post, content_markdown: "![](https://img.example.com/cat.png)"
    UploadedImage::Create.stubs(:call).with { post.update_columns(content_markdown: "Edited meanwhile") }.returns(stub(url: "https://ours/x.png"))

    Forum::Post::CopyRemoteImages.(post)

    assert_equal "Edited meanwhile", post.reload.content_markdown
  end

  test "records the copies as the post's uploads" do
    stub_image "https://img.example.com/cat.png"
    post = create :forum_post, content_markdown: "![](https://img.example.com/cat.png)"

    Forum::Post::CopyRemoteImages.(post)

    upload = UploadedImage.last
    assert_equal "https://img.example.com/cat.png", upload.origin
    assert_equal [upload.id], post.uploaded_image_references.pluck(:uploaded_image_id)
  end

  test "reuses the author's earlier copy of an image" do
    stub_image "https://img.example.com/cat.png"
    post = create :forum_post, content_markdown: "![](https://img.example.com/cat.png)"
    Forum::Post::CopyRemoteImages.(post)
    copy = UploadedImage.last

    Forum::Post::Update.(post, post.user, "Again: ![](https://img.example.com/cat.png)")
    Forum::Post::CopyRemoteImages.(post)

    assert_requested :get, "https://img.example.com/cat.png", times: 1
    assert_equal 1, UploadedImage.count
    assert_equal "Again: ![](#{copy.url})", post.reload.content_markdown
  end

  test "reuses a copy that a run discarded because of an edit" do
    post = create :forum_post, content_markdown: "![](https://img.example.com/cat.png)"
    Resolv.stubs(:getaddresses).with("img.example.com").returns(["93.184.216.34"])
    stub_request(:get, "https://img.example.com/cat.png").to_return do
      post.update_columns(content_markdown: "Edited: ![](https://img.example.com/cat.png)")
      { body: PNG, headers: { "Content-Type" => "image/png" } }
    end
    Forum::Post::CopyRemoteImages.(post)
    assert_equal "Edited: ![](https://img.example.com/cat.png)", post.reload.content_markdown

    Forum::Post::CopyRemoteImages.(post)

    assert_requested :get, "https://img.example.com/cat.png", times: 1
    assert_equal 1, UploadedImage.count
    assert_equal "Edited: ![](#{UploadedImage.last.url})", post.reload.content_markdown
  end

  test "doesn't reuse another user's copy" do
    stub_image "https://img.example.com/cat.png"
    Forum::Post::CopyRemoteImages.(create(:forum_post, content_markdown: "![](https://img.example.com/cat.png)"))
    post = create :forum_post, content_markdown: "![](https://img.example.com/cat.png)"

    Forum::Post::CopyRemoteImages.(post)

    assert_equal 2, UploadedImage.count
    assert_equal post.user, UploadedImage.last.user
    assert_includes post.reload.content_markdown, UploadedImage.last.url
  end

  test "a new post and an edit queue the job" do
    thread = create :forum_thread

    post = Forum::Post::Create.(thread, create(:user), "![](https://img.example.com/cat.png)")
    Forum::Post::Update.(post, post.user, "![](https://img.example.com/dog.png)")

    assert_equal(2, enqueued_jobs.count { |job| job["arguments"].first == "Forum::Post::CopyRemoteImages" })
  end

  test "a post without images doesn't queue the job" do
    post = Forum::Post::Create.(create(:forum_thread), create(:user), "Just words")
    Forum::Post::Update.(post, post.user, "More words")

    refute(enqueued_jobs.any? { |job| job["arguments"].first == "Forum::Post::CopyRemoteImages" })
  end

  test "defer queues nothing for a post without image syntax" do
    post = create :forum_post, content_markdown: "Just words"

    assert_no_enqueued_jobs(only: MandateJob) do
      assert_nil Forum::Post::CopyRemoteImages.defer(post)
    end
  end

  test "defer queues the job for a post with image syntax" do
    post = create :forum_post, content_markdown: "![](https://img.example.com/cat.png)"

    assert_enqueued_with(job: MandateJob, args: ["Forum::Post::CopyRemoteImages", post]) do
      Forum::Post::CopyRemoteImages.defer(post)
    end
  end

  private
  def stub_image(url, body: PNG, type: "image/png")
    host = URI(url).host
    (@stubbed_hosts ||= []) << host
    Resolv.stubs(:getaddresses).with(host).returns(["93.184.216.34"]) if @stubbed_hosts.one?
    stub_request(:get, url).to_return(body:, headers: { "Content-Type" => type })
  end
end
