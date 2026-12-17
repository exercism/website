class Forum::Post::CopyRemoteImages
  include Mandate

  queue_as :background

  MAX_IMAGES = 10
  IMAGE_SYNTAX = /!\[|<img/i

  initialize_with :post

  def self.defer(post, ...)
    return unless post.content_markdown.match?(IMAGE_SYNTAX)

    super
  end

  def call
    markdown = post.content_markdown
    copies = copyable_urls(markdown).first(MAX_IMAGES).filter_map { |url| copy(url) }.to_h
    return if copies.empty?

    rewritten = rewrite(markdown, copies)
    post.with_lock do
      # An edit since this job started has queued a job of its own.
      next unless post.content_markdown == markdown

      # The rewrite isn't an edit, so it makes no revision and leaves edited_at alone.
      post.update_columns(content_markdown: rewritten, content_html: Markdown::ParseForForum.(rewritten))
      post.update_uploaded_image_references
    end
  end

  private
  # Reads the rendered HTML, so an address inside a code block isn't taken for an image.
  def remote_urls(markdown)
    html = Markdown::Parse.(markdown.to_s, **Markdown::ParseForForum::PARSE_OPTIONS)
    Loofah.fragment(html).css("img").filter_map { |image| UploadedImage.remote_url_for(image["src"]) }.uniq
  end

  # An address we can't find in the markdown would be copied and never shown.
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

  def replace_address(text, url, copy_url)
    address = address_pattern(url)
    text.gsub(/(!\[(?:[^\[\]]|\[[^\[\]]*\])*\]\(\s*<?)#{address}(?=[\s)>"'])/) { "#{Regexp.last_match(1)}#{copy_url}" }.
      gsub(%r{(<img\b[^>]*?\bsrc\s*=\s*["']?)#{address}(?=["'\s>/])}i) { "#{Regexp.last_match(1)}#{copy_url}" }.
      gsub(/^( {0,3}\[[^\]]+\]:\s*<?)#{address}(?=[\s>]|\z)/) { "#{Regexp.last_match(1)}#{copy_url}" }
  end

  # The markdown can spell the rendered URL in other ways: HTTPS://Host:443/a%20b.png?x=1&amp;y=2
  # can be //host/a b.png?x=1&y=2, and a\(1\).png is a(1).png.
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
