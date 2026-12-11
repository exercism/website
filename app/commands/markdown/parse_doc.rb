class Markdown::ParseDoc
  include Mandate

  # Raw HTML is allowed through here and scrubbed later by Markdown::Parse.
  # The render options live here so that parsing and rendering share them.
  OPTIONS = {
    extension: { table: true, strikethrough: true, footnotes: true },
    render: { unsafe: true, attributes: true }
  }.freeze

  # autolink turns a bare URL such as https://example.com or www.example.com
  # into a link, as GitHub does.
  initialize_with :text, autolink: false

  def call
    Commonmarker.parse(text, options: autolink ? OPTIONS.merge(extension: OPTIONS[:extension].merge(autolink: true)) : OPTIONS)
  end
end
