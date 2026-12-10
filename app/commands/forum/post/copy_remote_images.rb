# Copies the images that a post takes from other sites into our uploaded
# images, and rewrites the post's markdown to use the copies, as Discourse
# does. Until then the post shows those images as links (see
# Forum::Post::LinkRemoteImages), so a reader's browser never calls another
# site. A post's author can't make us
# fetch from our own network, because UploadedImage::FetchRemote refuses
# those addresses.
#
# An image that can't be copied (a dead link, a file that is too big or the
# wrong type, a refused address, or an address we can't find in the markdown
# to rewrite) stays in the markdown, and the post shows it as a link. The rewrite isn't an edit, so it makes no revision and leaves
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
    copies = copyable_urls(markdown).first(MAX_IMAGES).filter_map { |url| copy(url) }.to_h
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

  # An address the markdown spells in a way we can't find would be copied and
  # never shown, so it stays a link.
  def copyable_urls(markdown)
    remote_urls(markdown).reject { |url| replace_address(markdown, url, "") == markdown }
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

  def rewrite(markdown, copies)
    copies.reduce(markdown) { |text, (url, copy_url)| replace_address(text, url, copy_url) }
  end

  # Only the image's own address changes: the target of ![](...), the src of
  # an <img>, or the address in a reference definition ([name]: ...) that
  # ![alt][name] uses.
  def replace_address(text, url, copy_url)
    address = address_pattern(url)
    text.gsub(/(!\[(?:[^\[\]]|\[[^\[\]]*\])*\]\(\s*<?)#{address}(?=[\s)>"'])/) { "#{Regexp.last_match(1)}#{copy_url}" }.
      gsub(%r{(<img\b[^>]*?\bsrc\s*=\s*["']?)#{address}(?=["'\s>/])}i) { "#{Regexp.last_match(1)}#{copy_url}" }.
      gsub(/^( {0,3}\[[^\]]+\]:\s*<?)#{address}(?=[\s>]|\z)/) { "#{Regexp.last_match(1)}#{copy_url}" }
  end

  # The url is the address as the rendered HTML has it, which the markdown can
  # spell in other ways: HTTPS://Host:443/a%20b.png?x=1&amp;y=2 can be written
  # //host/a b.png?x=1&y=2, and a\(1\).png is a(1).png.
  def address_pattern(url)
    uri = URI.parse(url)
    rest = url.sub(%r{\A[a-z]+://[^/?#]*}i, "")
    port = uri.port == uri.default_port ? "(?::#{uri.port})?" : ":#{uri.port}"
    %r{(?:(?i:https?):)?//(?i:#{Regexp.escape(uri.host)})#{port}#{spellings(rest)}}
  end

  def spellings(path)
    path.scan(/(?:%\h\h)+|./m).map do |part|
      if part.start_with?("%")
        decoded = URI.decode_uri_component(part).force_encoding(Encoding::UTF_8)
        next Regexp.escape(part) unless decoded.valid_encoding?

        "(?:(?i:#{Regexp.escape(part)})|#{decoded.chars.map { |char| spelling(char) }.join})"
      else
        spelling(part)
      end
    end.join
  end

  def spelling(char)
    entity = ENTITIES[char]
    escaped = char.match?(/[[:punct:]]/) && char.ascii_only? ? "\\\\?#{Regexp.escape(char)}" : Regexp.escape(char)
    entity ? "(?:#{escaped}|#{Regexp.escape(entity)})" : escaped
  end

  ENTITIES = { "&" => "&amp;", "<" => "&lt;", ">" => "&gt;", '"' => "&quot;", "'" => "&#39;" }.freeze
  private_constant :ENTITIES
end
