class Markdown::ParseDoc
  include Mandate

  # Raw HTML is allowed through here and scrubbed later by Markdown::Parse.
  # The render options live here so that parsing and rendering share them.
  OPTIONS = {
    extension: { table: true, strikethrough: true, footnotes: true },
    render: { unsafe: true, attributes: true }
  }.freeze

  initialize_with :text

  def call
    Commonmarker.parse(text, options: OPTIONS)
  end
end
