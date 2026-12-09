# Copies the images that a post takes from other sites into our uploaded
# images, and rewrites the post's markdown to use the copies, as Discourse
# does. Until then the post shows those images as links (see
# Forum::Post::LinkRemoteImages), so a reader's browser never calls another
# site. A post's author can't make us
# fetch from our own network, because UploadedImage::FetchRemote refuses
# those addresses.
#
# An image that can't be copied (a dead link, a file that is too big or the
# wrong type, a refused address) stays in the markdown, and the post shows it
# as a link. The rewrite isn't an edit, so it makes no revision and leaves
# edited_at alone.
#
# If the author already has a copy of an image, the post uses it, so running
# again (after an edit, say) never makes a second copy.
class Forum::Post::CopyRemoteImages
  include Mandate

  queue_as :background

  # A post with more images than this keeps the rest as links.
  MAX_IMAGES = 10

  initialize_with :post

  def call
    markdown = post.content_markdown
    copies = remote_urls(markdown).first(MAX_IMAGES).filter_map { |url| copy(url) }.to_h
    return if copies.empty?

    rewritten = rewrite(markdown, copies)
    post.with_lock do
      # An edit since this job started has queued a job of its own.
      next unless post.content_markdown == markdown

      post.update_columns(content_markdown: rewritten, content_html: Forum::Post::RenderMarkdown.(rewritten))
      post.update_uploaded_image_references
    end
  end

  private
  # The images are found in the rendered HTML, so that an address inside a
  # code block isn't taken for an image.
  def remote_urls(markdown)
    html = Forum::Post::ScrubHTML.(Markdown::Parse.(markdown.to_s, **Forum::Post::RenderMarkdown::MARKDOWN_OPTIONS))
    Loofah.fragment(html).css("img").filter_map { |image| UploadedImage.remote_url_for(image["src"]) }.uniq
  end

  def copy(url)
    existing = UploadedImage.where(user: post.user, origin: url).order(:id).last
    return [url, existing.url] if existing

    file = UploadedImage::FetchRemote.(url)
    [url, UploadedImage::Create.(post.user, file, origin: url).url]
  rescue UploadedImage::FetchRemote::Error, ActiveRecord::RecordInvalid => e
    Rails.logger.info("Forum post #{post.id}: could not copy #{url}: #{e.message}")
    nil
  ensure
    file&.tempfile&.close!
  end

  # Only the image's own address changes: the target of ![](...) or the src of
  # an <img>. The address can be written without its scheme (//host/x.png).
  def rewrite(markdown, copies)
    copies.reduce(markdown) do |text, (url, copy_url)|
      address = Regexp.union(url, url.delete_prefix("https:"), url.sub(/\Ahttps:/, "http:"))
      text.gsub(/(!\[[^\]]*\]\(\s*<?)#{address}(?=[\s)>"'])/) { "#{Regexp.last_match(1)}#{copy_url}" }.
        gsub(%r{(<img\b[^>]*?\bsrc\s*=\s*["']?)#{address}(?=["'\s>/])}i) { "#{Regexp.last_match(1)}#{copy_url}" }
    end
  end
end
