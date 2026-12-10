# Turns each image that is on another site into a link to it, in the rendered
# HTML of a forum post or a private message. The page would otherwise load the
# image from that site, which shows the reader's address to whoever runs it.
# For a post, Forum::Post::CopyRemoteImages copies the image into our uploaded
# images and rewrites the markdown, and after that the post shows the image
# again.
#
# Images with a src that isn't a web address (such as data:) are dropped, with
# their alt text left in their place.
class Markdown::LinkRemoteImages
  include Mandate

  initialize_with :html

  def call
    return html unless html.to_s.match?(/<img/i)

    fragment = Loofah.fragment(html)
    fragment.css("img").each { |image| replace(image) }
    fragment.to_s
  end

  private
  def replace(image)
    src = image["src"].to_s
    return if UploadedImage.own_url?(src)

    remote_url = UploadedImage.remote_url_for(src)
    return image.replace(Nokogiri::XML::Text.new(image["alt"].to_s, image.document)) if remote_url.nil?

    link = Nokogiri::XML::Node.new("a", image.document)
    link["href"] = remote_url
    link["rel"] = "nofollow"
    link.content = image["alt"].presence || remote_url
    image.replace(link)
  end
end
